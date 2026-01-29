import { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { AuthRequest } from '../middleware/auth.middleware';
import { AppError } from '../middleware/errorHandler';
import { uploadFile } from '../utils/supabase.util';

const prisma = new PrismaClient();

// Define approval flows based on role (HR removed from approval chain)
const getApprovalFlow = (role: string): string[] => {
  switch (role) {
    case 'Teacher':
      return ['HOD', 'IC', 'VC'];
    case 'HOD':
    case 'Registrar':
      return ['IC', 'VC'];
    case 'HR':
      return []; // HR doesn't need approval
    case 'IC':
      return ['VC'];
    case 'VC':
      return []; // VC is the final approver (no HR approval needed)
    default:
      // Administrative Staff (anyone not in the above categories)
      return ['HOD', 'Registrar', 'IC', 'VC'];
  }
};

// Calculate leave days from date range
const calculateLeaveDays = (fromDate: Date, toDate: Date, isHalfDay: boolean): number => {
  if (isHalfDay) return 1; // Half day is considered as full day
  const diffTime = Math.abs(toDate.getTime() - fromDate.getTime());
  const days = Math.ceil(diffTime / (1000 * 60 * 60 * 24)) + 1;
  return days;
};

// Check if leave qualifies for short leave approval (5 days or less, HOD final approval)
// Note: Half days are counted as full days (1 day)
const isShortLeaveApproval = (leaveDays: number, currentApprover: string): boolean => {
  return leaveDays <= 5 && currentApprover === 'HOD';
};

const getNextApprover = (currentRole: string, approvalFlow: string[]): string | null => {
  const currentIndex = approvalFlow.indexOf(currentRole);
  if (currentIndex === -1 || currentIndex === approvalFlow.length - 1) {
    return null;
  }
  return approvalFlow[currentIndex + 1];
};

const createNotification = async (
  userId: number,
  title: string,
  body: string,
) => {
  await prisma.notification.create({
    data: {
      userId,
      title,
      body,
    },
  });
};

const getUsersByRole = async (role: string, departmentId?: number): Promise<number[]> => {
  const where: any = {
    role: role as any, // Cast to handle enum type
    status: 'Active',
  };

  // For HOD role, filter by department to get only the relevant HOD
  if (role === 'HOD' && departmentId) {
    where.departmentId = departmentId;
  }

  const users = await prisma.user.findMany({
    where,
    select: {
      id: true,
    },
  });
  return users.map(u => u.id);
};

export const create = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { userId, leaveType: leaveTypeName, fromDate, toDate, reason, isHalfDay } = req.body;
    const userIdStr = Array.isArray(userId) ? userId[0] : userId;
    const userIdInt = parseInt(userIdStr);
    const file = req.file;

    const user = await prisma.user.findUnique({
      where: { id: userIdInt },
      include: {
        department: true,
      },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    // Find leave type by name
    const leaveType = await prisma.leaveType.findUnique({
      where: { name: leaveTypeName },
    });

    if (!leaveType) {
      return next(new AppError(`Leave type '${leaveTypeName}' not found`, 404));
    }

    const from = new Date(fromDate);
    const to = new Date(toDate);

    if (from > to) {
      return next(new AppError('fromDate must be before or equal to toDate', 400));
    }

    // Calculate requested days
    const requestedDays = calculateLeaveDays(from, to, Boolean(isHalfDay));

    // Get applicable leave policy
    const currentYear = new Date().getFullYear();
    const leavePolicy = await prisma.leavePolicy.findFirst({
      where: {
        leaveTypeId: leaveType.id,
        // OR: [
        //   { eligibility: 'For All Employees' },
        //   {
        //     AND: [
        //       { eligibility: 'Faculty' },
        //       { OR: [
        //         { departmentType: 'Academic' },
        //         { departmentType: 'For All Department Types' }
        //       ]}
        //     ]
        //   },
        //   {
        //     AND: [
        //       { eligibility: 'Non-Faculty' },
        //       { OR: [
        //         { departmentType: 'Administrative' },
        //         { departmentType: 'For All Department Types' }
        //       ]}
        //     ]
        //   }
        // ],
        AND: [
          user.gender === 'Male' ? { isForMale: true } : { isForFemale: true }
        ]
      },
    });

    if (!leavePolicy) {
      return next(new AppError(`No leave policy found for '${leaveTypeName}' applicable to you`, 400));
    }

    // Get already consumed + pending leaves for this leave type in current year
    const existingLeaves = await prisma.leaveRequest.findMany({
      where: {
        userId: userIdInt,
        leaveTypeId: leaveType.id,
        status: { in: ['Approved', 'Pending'] },
        // Include leaves that overlap with current year
        OR: [
          {
            fromDate: {
              gte: new Date(currentYear, 0, 1),
              lte: new Date(currentYear, 11, 31),
            },
          },
          {
            toDate: {
              gte: new Date(currentYear, 0, 1),
              lte: new Date(currentYear, 11, 31),
            },
          },
        ],
      },
    });

    const usedDays = existingLeaves.reduce((total, leave) => {
      const leaveFrom = new Date(leave.fromDate);
      const leaveTo = new Date(leave.toDate);
      const diff = Math.abs(leaveTo.getTime() - leaveFrom.getTime());
      const days = leave.isHalfDay ? 0.5 : Math.ceil(diff / (1000 * 60 * 60 * 24)) + 1;
      return total + days;
    }, 0);

    const remainingDays = leavePolicy.noOfDays - usedDays;

    if (requestedDays > remainingDays) {
      return next(new AppError(
        `Insufficient leave balance. You have ${remainingDays} ${leaveTypeName} day(s) remaining, but requested ${requestedDays} day(s).`,
        400
      ));
    }

    let attachmentPath: string | null = null;

    if (file) {
      try {
        const bucket = process.env.SUPABASE_BUCKET_DOCS || 'docs';
        const extension = file.originalname.split('.').pop();
        const filename = `leave-${Date.now()}.${extension}`;
        const path = `leaves/${userIdInt}/${filename}`;

        const { publicUrl, error } = await uploadFile(bucket, path, file);

        if (error) {
          console.error('File upload error:', error);
          // Don't fail the entire leave request if file upload fails
          // Just log the error and continue without attachment
          console.warn(`File upload failed for leave request, continuing without attachment: ${error.message || error}`);
        } else {
          attachmentPath = publicUrl;
        }
      } catch (uploadError) {
        console.error('Unexpected file upload error:', uploadError);
        // Continue without attachment rather than failing the entire request
      }
    }

    // Determine approval flow based on user role
    const approvalFlow = getApprovalFlow(user.role);
    const firstApprover = approvalFlow.length > 0 ? approvalFlow[0] : null;

    const leave = await prisma.leaveRequest.create({
      data: {
        userId: userIdInt,
        leaveTypeId: leaveType.id,
        fromDate: from,
        toDate: to,
        reason,
        isHalfDay: Boolean(isHalfDay),
        attachmentPath,
        currentApprover: firstApprover,
        status: firstApprover ? 'Pending' : 'Approved', // Auto-approve if no approval needed
      },
      include: {
        user: {
          select: {
            id: true,
            name: true,
            department: true,
            designation: true,
          },
        },
        leaveType: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    });

    // Create notifications for the first approver(s)
    if (firstApprover) {
      // Pass departmentId for HOD to notify only the relevant department's HOD
      const approverIds = await getUsersByRole(firstApprover, user.departmentId);
      for (const approverId of approverIds) {
        await createNotification(
          approverId,
          'New Leave Request',
          `${user.name} has applied for ${leaveType.name} leave from ${from.toLocaleDateString()} to ${to.toLocaleDateString()}`,
        );
      }
    }

    res.status(201).json(leave);
  } catch (error) {
    next(error);
  }
};

export const getAll = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const limit = parseInt(req.query.limit as string) || 10;
    const offset = parseInt(req.query.offset as string) || 0;
    const userId = req.query.userId as string;
    const status = req.query.status as string;
    const pendingForMe = req.query.pendingForMe === 'true';

    const where: any = {};

    // If user wants to see their own leave requests
    if (userId && req.user?.id) {
      where.userId = req.user.id;
    }

    // If user wants to see leaves pending for their approval
    if (pendingForMe && req.user!.role) {
      // HR should not see any leaves as pending for approval since they don't approve anymore
      if (req.user!.role === 'HR') {
        // Return empty result for HR when they try to see pending leaves
        return res.json({
          data: [],
          total: 0,
          limit,
          offset,
        });
      }
      
      where.currentApprover = req.user!.role;
      where.status = 'Pending';
      
      // HODs should only see leave requests from their own department
      if (req.user!.role === 'HOD') {
        where.user = {
          departmentId: req.user!.departmentId,
        };
      }
    }

    if (status && !pendingForMe) {
      where.status = status;
    }

    const [leaves, total] = await Promise.all([
      prisma.leaveRequest.findMany({
        where,
        include: {
          user: {
            select: {
              id: true,
              name: true,
              role: true,
              department: true,
              designation: true,
            },
          },
          leaveType: {
            select: {
              id: true,
              name: true,
            },
          },
        },
        take: limit,
        skip: offset,
        orderBy: { appliedAt: 'desc' },
      }),
      prisma.leaveRequest.count({ where }),
    ]);

    res.json({
      data: leaves,
      total,
      limit,
      offset,
    });
  } catch (error) {
    next(error);
  }
};

export const getOne = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const idStr = Array.isArray(id) ? id[0] : id;
    const idInt = parseInt(idStr);

    if (isNaN(idInt)) {
      return next(new AppError('Invalid leave request ID', 400));
    }

    const leave = await prisma.leaveRequest.findUnique({
      where: { id: idInt },
      include: {
        user: {
          include: {
            department: true,
            designation: true,
          },
        },
        leaveType: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    });

    if (!leave) {
      return next(new AppError(`Leave request with ID ${idInt} not found`, 404));
    }

    if (req.user!.role === 'USER' && leave.userId !== req.user!.id) {
      return next(new AppError('You can only view your own leave requests', 403));
    }

    res.json(leave);
  } catch (error) {
    next(error);
  }
};

export const approve = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const idStr = Array.isArray(id) ? id[0] : id;
    const idInt = parseInt(idStr);
    const { reviewComments } = req.body;

    if (isNaN(idInt)) {
      return next(new AppError('Invalid leave request ID', 400));
    }

    const leave = await prisma.leaveRequest.findUnique({
      where: { id: idInt },
      include: {
        user: {
          select: {
            id: true,
            name: true,
            role: true,
            departmentId: true,
          },
        },
        leaveType: true,
      },
    });

    if (!leave) {
      return next(new AppError(`Leave request with ID ${idInt} not found`, 404));
    }

    if (leave.status !== 'Pending') {
      return next(new AppError('Leave request is not pending', 400));
    }

    // Check if the current user has the right role to approve
    if (leave.currentApprover !== req.user!.role) {
      return next(new AppError(`Only ${leave.currentApprover} can approve this leave request at this stage`, 403));
    }

    // Calculate leave days to determine approval flow
    const leaveDays = calculateLeaveDays(leave.fromDate, leave.toDate, leave.isHalfDay);
    
    // Check if approving this leave would exceed the user's leave balance
    const currentYear = new Date().getFullYear();
    
    // Get user's approved leaves for this leave type in current year
    const existingApprovedLeaves = await prisma.leaveRequest.findMany({
      where: {
        userId: leave.userId,
        leaveTypeId: leave.leaveTypeId,
        status: 'Approved',
        fromDate: {
          gte: new Date(currentYear, 0, 1),
          lte: new Date(currentYear, 11, 31),
        },
      },
    });

    // Calculate already consumed days
    const consumedDays = existingApprovedLeaves.reduce((total, approvedLeave) => {
      return total + calculateLeaveDays(new Date(approvedLeave.fromDate), new Date(approvedLeave.toDate), approvedLeave.isHalfDay);
    }, 0);

    // Get applicable leave policy
    const user = await prisma.user.findUnique({
      where: { id: leave.userId },
      select: { gender: true },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    const leavePolicy = await prisma.leavePolicy.findFirst({
      where: {
        leaveTypeId: leave.leaveTypeId,
        AND: [
          user.gender === 'Male' ? { isForMale: true } : { isForFemale: true }
        ]
      },
    });

    if (!leavePolicy) {
      return next(new AppError('No applicable leave policy found', 400));
    }

    // Check if approving would exceed the limit
    const totalAfterApproval = consumedDays + leaveDays;
    if (totalAfterApproval > leavePolicy.noOfDays) {
      return next(new AppError(
        `Cannot approve: This would exceed the annual leave limit. ` +
        `Already consumed: ${consumedDays} days, Requesting: ${leaveDays} days, ` +
        `Total would be: ${totalAfterApproval} days, Limit: ${leavePolicy.noOfDays} days`,
        400
      ));
    }
    
    // Get the approval flow for the leave applicant
    const approvalFlow = getApprovalFlow(leave.user.role);
    const nextApprover = getNextApprover(req.user!.role, approvalFlow);

    // Check if this is a short leave (5 days or less) and HOD is approving
    const isShortLeave = isShortLeaveApproval(leaveDays, req.user!.role);
    
    let newStatus = 'Pending';
    let finalNextApprover = nextApprover;
    
    if (isShortLeave) {
      // For short leaves, HOD approval is final
      newStatus = 'Approved';
      finalNextApprover = null;
    } else if (!nextApprover) {
      // This is the final approval for normal leaves
      newStatus = 'Approved';
    }

    const updated = await prisma.leaveRequest.update({
      where: { id: idInt },
      data: {
        status: newStatus as any, // Cast to handle enum type
        reviewComments: reviewComments || null,
        currentApprover: finalNextApprover,
      },
      include: {
        user: {
          select: {
            id: true,
            name: true,
          },
        },
        leaveType: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    });

    // Notify the applicant about this approval phase
    await createNotification(
      leave.userId,
      newStatus === 'Approved' ? 'Leave Request Approved' : 'Leave Request Progressing',
      newStatus === 'Approved'
        ? `Your ${leave.leaveType.name} leave request (${leaveDays} day${leaveDays !== 1 ? 's' : ''}) from ${leave.fromDate.toLocaleDateString()} to ${leave.toDate.toLocaleDateString()} has been fully approved by ${req.user!.role}`
        : `Your ${leave.leaveType.name} leave request has been approved by ${req.user!.role}. Now pending ${nextApprover} approval.`,
    );

    // Handle notifications based on approval type
    if (isShortLeave) {
      // For short leaves approved by HOD, notify the next approver in chain (IC) as information only
      if (nextApprover) {
        const approverIds = await getUsersByRole(nextApprover, leave.user.departmentId);
        for (const approverId of approverIds) {
          await createNotification(
            approverId,
            'Leave Approved - Notification',
            `${leave.user.name}'s ${leave.leaveType.name} leave request (${leaveDays} day${leaveDays !== 1 ? 's' : ''}) from ${leave.fromDate.toLocaleDateString()} to ${leave.toDate.toLocaleDateString()} was approved by ${req.user!.role} (Short Leave - No further approval required)`,
          );
        }
      }
      
      // Also notify HR about the short leave approval
      const hrIds = await getUsersByRole('HR');
      for (const hrId of hrIds) {
        await createNotification(
          hrId,
          'Short Leave Approved - Notification',
          `${leave.user.name}'s ${leave.leaveType.name} leave request (${leaveDays} day${leaveDays !== 1 ? 's' : ''}) was approved by ${req.user!.role} (Short Leave)`,
        );
      }
    } else if (finalNextApprover) {
      // Normal flow - notify next approver for actual approval
      const approverIds = await getUsersByRole(finalNextApprover, leave.user.departmentId);
      for (const approverId of approverIds) {
        await createNotification(
          approverId,
          'Pending Leave Approval',
          `${leave.user.name}'s ${leave.leaveType.name} leave request (${leaveDays} day${leaveDays !== 1 ? 's' : ''}) has been approved by ${req.user!.role} and is now pending your approval`,
        );
      }
    } else {
      // Final approval for normal leaves - notify HR
      const hrIds = await getUsersByRole('HR');
      for (const hrId of hrIds) {
        await createNotification(
          hrId,
          'Leave Approved - Notification',
          `${leave.user.name}'s ${leave.leaveType.name} leave request (${leaveDays} day${leaveDays !== 1 ? 's' : ''}) from ${leave.fromDate.toLocaleDateString()} to ${leave.toDate.toLocaleDateString()} was approved by ${req.user!.role}`,
        );
      }
    }

    res.json(updated);
  } catch (error) {
    next(error);
  }
};

export const reject = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const idStr = Array.isArray(id) ? id[0] : id;
    const idInt = parseInt(idStr);
    const { reviewComments } = req.body;

    if (isNaN(idInt)) {
      return next(new AppError('Invalid leave request ID', 400));
    }

    const leave = await prisma.leaveRequest.findUnique({
      where: { id: idInt },
      include: {
        user: true,
        leaveType: true,
      },
    });

    if (!leave) {
      return next(new AppError(`Leave request with ID ${idInt} not found`, 404));
    }

    if (leave.status !== 'Pending') {
      return next(new AppError('Leave request is not pending', 400));
    }

    // Check if the current user has the right role to reject
    if (leave.currentApprover !== req.user!.role) {
      return next(new AppError(`Only ${leave.currentApprover} can reject this leave request at this stage`, 403));
    }

    if (!reviewComments) {
      return next(new AppError('Review comments are required for rejection', 400));
    }

    // Calculate leave days for notification
    const leaveDays = calculateLeaveDays(leave.fromDate, leave.toDate, leave.isHalfDay);

    const updated = await prisma.leaveRequest.update({
      where: { id: idInt },
      data: {
        status: 'Rejected' as any, // Cast to handle enum type
        reviewComments,
        currentApprover: null,
      },
      include: {
        user: {
          select: {
            id: true,
            name: true,
          },
        },
        leaveType: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    });

    // Notify the applicant about rejection
    await createNotification(
      leave.userId,
      'Leave Request Rejected',
      `Your ${leave.leaveType.name} leave request (${leaveDays} day${leaveDays !== 1 ? 's' : ''}) has been rejected by ${req.user!.role}. Reason: ${reviewComments}`,
    );

    // Also notify HR about the rejection
    const hrIds = await getUsersByRole('HR');
    for (const hrId of hrIds) {
      await createNotification(
        hrId,
        'Leave Rejected - Notification',
        `${leave.user.name}'s ${leave.leaveType.name} leave request (${leaveDays} day${leaveDays !== 1 ? 's' : ''}) from ${leave.fromDate.toLocaleDateString()} to ${leave.toDate.toLocaleDateString()} was rejected by ${req.user!.role}. Reason: ${reviewComments}`,
      );
    }

    res.json(updated);
  } catch (error) {
    next(error);
  }
};

export const getLeaveTypes = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const leaveTypes = await prisma.leaveType.findMany({
      orderBy: { name: 'asc' },
    });
    res.json(leaveTypes);
  } catch (error) {
    next(error);
  }
};

export const getLeavePolicies = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const policies = await prisma.leavePolicy.findMany({
      include: {
        leaveType: {
          select: {
            id: true,
            name: true,
          },
        },
      },
      orderBy: { leaveTypeId: 'asc' },
    });
    res.json(policies);
  } catch (error) {
    next(error);
  }
};

export const getLeaveStats = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const userId = req.user!.id;
    const currentYear = new Date().getFullYear();
    
    // Get user details to determine applicable leave policies
    const user = await prisma.user.findUnique({
      where: { id: userId },
      include: {
        department: true,
        designation: true,
      },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    console.log(`=== LEAVE STATS DEBUG FOR USER ${userId} (${user.name}) ===`);

    // Get ALL leave requests for this user in current year
    const allUserLeaves = await prisma.leaveRequest.findMany({
      where: {
        userId: userId,
        fromDate: {
          gte: new Date(currentYear, 0, 1),
          lte: new Date(currentYear, 11, 31),
        },
      },
      include: {
        leaveType: true,
      },
      orderBy: { appliedAt: 'desc' },
    });

    console.log(`Found ${allUserLeaves.length} total leave requests for ${currentYear}`);

    // Get all leave types with their policies
    const leaveTypes = await prisma.leaveType.findMany({
      include: {
        leavePolicies: {
          where: {
            AND: [
              user.gender === 'Male' ? { isForMale: true } : { isForFemale: true }
            ]
          },
        },
      },
    });

    // Calculate statistics for each leave type
    const leaveStats = leaveTypes.map(leaveType => {
      const policy = leaveType.leavePolicies[0]; // Take the first applicable policy
      
      // Filter leaves for this specific leave type
      const userLeavesForType = allUserLeaves.filter(leave => leave.leaveTypeId === leaveType.id);

      console.log(`\n--- Processing ${leaveType.name} ---`);
      console.log(`Policy found:`, policy ? `${policy.noOfDays} days` : 'No policy');
      console.log(`User leaves for this type:`, userLeavesForType.length);

      // Calculate consumed days (only Approved leaves count as consumed)
      const approvedLeaves = userLeavesForType.filter(leave => leave.status === 'Approved');
      const consumedDays = approvedLeaves.reduce((total, leave) => {
        const days = calculateLeaveDays(new Date(leave.fromDate), new Date(leave.toDate), leave.isHalfDay);
        console.log(`  Approved: ${leave.fromDate.toDateString()} to ${leave.toDate.toDateString()} = ${days} days (Half: ${leave.isHalfDay})`);
        return total + days;
      }, 0);

      // Count pending leaves
      const pendingLeaves = userLeavesForType.filter(leave => leave.status === 'Pending');
      const pendingDays = pendingLeaves.reduce((total, leave) => {
        const days = calculateLeaveDays(new Date(leave.fromDate), new Date(leave.toDate), leave.isHalfDay);
        console.log(`  Pending: ${leave.fromDate.toDateString()} to ${leave.toDate.toDateString()} = ${days} days (Half: ${leave.isHalfDay})`);
        return total + days;
      }, 0);

      // Calculate remaining days (only subtract consumed/approved leaves)
      const totalAllowed = policy ? policy.noOfDays : 0;
      const remainingDays = Math.max(0, totalAllowed - consumedDays);

      console.log(`${leaveType.name} SUMMARY:`);
      console.log(`  - Total Allowed: ${totalAllowed}`);
      console.log(`  - Consumed: ${consumedDays} (from ${approvedLeaves.length} approved leaves)`);
      console.log(`  - Pending: ${pendingDays} (from ${pendingLeaves.length} pending leaves) - NOT subtracted from remaining`);
      console.log(`  - Remaining: ${remainingDays}`);
      console.log(`  - Calculation: ${totalAllowed} - ${consumedDays} = ${remainingDays}`);

      return {
        leaveType: {
          id: leaveType.id,
          name: leaveType.name,
        },
        policy: policy ? {
          id: policy.id,
          totalAllowedDays: policy.noOfDays,
          eligibility: policy.eligibility,
          departmentType: policy.departmentType,
          isFullPaid: policy.isFullPaid,
          isHalfPaid: policy.isHalfPaid,
          canBeShortLeave: policy.canBeShortLeave,
          canBeFullLeave: policy.canBeFullLeave,
        } : null,
        statistics: {
          totalAllowedDays: totalAllowed,
          consumedDays,
          pendingDays,
          remainingDays,
          totalLeavesTaken: approvedLeaves.length,
          pendingLeaves: pendingLeaves.length,
        },
        recentLeaves: userLeavesForType.slice(0, 5).map(leave => ({
          id: leave.id,
          fromDate: leave.fromDate,
          toDate: leave.toDate,
          reason: leave.reason,
          status: leave.status,
          appliedAt: leave.appliedAt,
          reviewComments: leave.reviewComments,
        })),
      };
    });

    // Filter out leave types that don't have applicable policies (unless they have existing leaves)
    const filteredStats = leaveStats.filter(stat => 
      stat.policy !== null || stat.recentLeaves.length > 0
    );

    // Calculate overall summary
    const overallSummary = {
      totalLeaveTypes: filteredStats.length,
      totalConsumedDays: filteredStats.reduce((sum, stat) => sum + stat.statistics.consumedDays, 0),
      totalPendingDays: filteredStats.reduce((sum, stat) => sum + stat.statistics.pendingDays, 0),
      totalRemainingDays: filteredStats.reduce((sum, stat) => sum + stat.statistics.remainingDays, 0),
      totalLeavesTaken: filteredStats.reduce((sum, stat) => sum + stat.statistics.totalLeavesTaken, 0),
      totalPendingLeaves: filteredStats.reduce((sum, stat) => sum + stat.statistics.pendingLeaves, 0),
    };

    console.log(`\n=== OVERALL SUMMARY ===`);
    console.log(`Total Consumed Days: ${overallSummary.totalConsumedDays}`);
    console.log(`Total Pending Days: ${overallSummary.totalPendingDays}`);
    console.log(`Total Remaining Days: ${overallSummary.totalRemainingDays}`);

    res.json({
      year: currentYear,
      user: {
        id: user.id,
        name: user.name,
        department: user.department.name,
        designation: user.designation.name,
        gender: user.gender,
      },
      overallSummary,
      leaveTypeStats: filteredStats,
    });
  } catch (error) {
    console.error('Error in getLeaveStats:', error);
    next(error);
  }
};

export const debugLeaveData = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const userId = req.user!.id;
    const currentYear = new Date().getFullYear();

    // Get user info
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, name: true, gender: true },
    });

    // Get all leave requests for this user in current year
    const allLeaves = await prisma.leaveRequest.findMany({
      where: {
        userId: userId,
        fromDate: {
          gte: new Date(currentYear, 0, 1),
          lte: new Date(currentYear, 11, 31),
        },
      },
      include: {
        leaveType: true,
      },
      orderBy: { appliedAt: 'desc' },
    });

    // Get all leave policies
    const allPolicies = await prisma.leavePolicy.findMany({
      include: {
        leaveType: true,
      },
    });

    // Get applicable policies for this user
    const applicablePolicies = await prisma.leavePolicy.findMany({
      where: {
        AND: [
          user!.gender === 'Male' ? { isForMale: true } : { isForFemale: true }
        ]
      },
      include: {
        leaveType: true,
      },
    });

    res.json({
      user,
      currentYear,
      allLeaves: allLeaves.map(leave => ({
        id: leave.id,
        leaveType: leave.leaveType.name,
        fromDate: leave.fromDate,
        toDate: leave.toDate,
        status: leave.status,
        isHalfDay: leave.isHalfDay,
        calculatedDays: calculateLeaveDays(leave.fromDate, leave.toDate, leave.isHalfDay),
      })),
      allPolicies: allPolicies.map(policy => ({
        id: policy.id,
        leaveType: policy.leaveType.name,
        noOfDays: policy.noOfDays,
        eligibility: policy.eligibility,
        isForMale: policy.isForMale,
        isForFemale: policy.isForFemale,
      })),
      applicablePolicies: applicablePolicies.map(policy => ({
        id: policy.id,
        leaveType: policy.leaveType.name,
        noOfDays: policy.noOfDays,
        eligibility: policy.eligibility,
      })),
    });
  } catch (error) {
    next(error);
  }
};

export const getLeaveBalance = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const userId = req.user!.id;
    const currentYear = new Date().getFullYear();
    
    // Get user details
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        name: true,
        gender: true,
      },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    // Get user's leaves for current year
    const userLeaves = await prisma.leaveRequest.findMany({
      where: {
        userId: userId,
        // Include leaves that start in current year
        fromDate: {
          gte: new Date(currentYear, 0, 1),
          lte: new Date(currentYear, 11, 31),
        },
      },
      include: {
        leaveType: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    });

    // Get applicable leave policies
    const leavePolicies = await prisma.leavePolicy.findMany({
      where: {
        // Gender-based filtering
        AND: [
          user.gender === 'Male' ? { isForMale: true } : { isForFemale: true }
        ]
      },
      include: {
        leaveType: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    });

    console.log(`User ${userId} - Processing ${userLeaves.length} leaves for year ${currentYear}`);
    console.log(`Found ${leavePolicies.length} applicable leave policies`);

    // Calculate quick summary (only Approved leaves count as consumed)
    const totalApprovedDays = userLeaves
      .filter(leave => leave.status === 'Approved')
      .reduce((total, leave) => {
        const days = calculateLeaveDays(new Date(leave.fromDate), new Date(leave.toDate), leave.isHalfDay);
        console.log(`Approved: ${leave.leaveType.name} ${leave.fromDate} to ${leave.toDate} = ${days} days`);
        return total + days;
      }, 0);

    const totalPendingDays = userLeaves
      .filter(leave => leave.status === 'Pending')
      .reduce((total, leave) => {
        const days = calculateLeaveDays(new Date(leave.fromDate), new Date(leave.toDate), leave.isHalfDay);
        console.log(`Pending: ${leave.leaveType.name} ${leave.fromDate} to ${leave.toDate} = ${days} days`);
        return total + days;
      }, 0);

    const totalAllowedDays = leavePolicies.reduce((sum, policy) => {
      console.log(`Policy: ${policy.leaveType.name} = ${policy.noOfDays} days`);
      return sum + policy.noOfDays;
    }, 0);
    
    // Only subtract approved leaves, not pending ones
    const totalRemainingDays = Math.max(0, totalAllowedDays - totalApprovedDays);
    
    console.log(`Summary - Allowed: ${totalAllowedDays}, Approved: ${totalApprovedDays}, Pending: ${totalPendingDays} (not subtracted)`);
    console.log(`Remaining calculation: ${totalAllowedDays} - ${totalApprovedDays} = ${totalRemainingDays}`);

    res.json({
      year: currentYear,
      summary: {
        totalAllowedDays,
        consumedDays: totalApprovedDays,
        pendingDays: totalPendingDays,
        remainingDays: totalRemainingDays,
        totalLeavesTaken: userLeaves.filter(leave => leave.status === 'Approved').length,
        pendingLeaves: userLeaves.filter(leave => leave.status === 'Pending').length,
        rejectedLeaves: userLeaves.filter(leave => leave.status === 'Rejected').length,
      },
    });
  } catch (error) {
    next(error);
  }
};

export const getTodayEmployeeStatus = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const today = new Date();
    today.setHours(0, 0, 0, 0); // Start of today
    
    const endOfToday = new Date(today);
    endOfToday.setHours(23, 59, 59, 999); // End of today

    // Get all active employees
    const allEmployees = await prisma.user.findMany({
      where: {
        status: 'Active',
      },
      select: {
        id: true,
        name: true,
        email: true,
        role: true,
        department: {
          select: {
            id: true,
            name: true,
          },
        },
        designation: {
          select: {
            id: true,
            name: true,
          },
        },
      },
      orderBy: [
        { department: { name: 'asc' } },
        { name: 'asc' },
      ],
    });

    // Get all approved leave requests that cover today
    const todayLeaves = await prisma.leaveRequest.findMany({
      where: {
        status: 'Approved',
        fromDate: { lte: endOfToday },
        toDate: { gte: today },
      },
      include: {
        user: {
          select: {
            id: true,
            name: true,
          },
        },
        leaveType: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    });

    // Create a map of users on leave today
    const usersOnLeaveToday = new Map();
    todayLeaves.forEach(leave => {
      usersOnLeaveToday.set(leave.userId, {
        leaveType: leave.leaveType.name,
        isHalfDay: leave.isHalfDay,
        fromDate: leave.fromDate,
        toDate: leave.toDate,
        reason: leave.reason,
      });
    });

    // Build employee status list
    const employeeStatusList = allEmployees.map(employee => {
      const leaveInfo = usersOnLeaveToday.get(employee.id);
      
      return {
        id: employee.id,
        name: employee.name,
        email: employee.email,
        role: employee.role,
        department: employee.department,
        designation: employee.designation,
        status: leaveInfo ? 'Leave' : 'Present',
        leaveDetails: leaveInfo ? {
          leaveType: leaveInfo.leaveType,
          isHalfDay: leaveInfo.isHalfDay,
          fromDate: leaveInfo.fromDate,
          toDate: leaveInfo.toDate,
          reason: leaveInfo.reason,
        } : null,
      };
    });

    // Calculate summary statistics
    const totalEmployees = employeeStatusList.length;
    const employeesOnLeave = employeeStatusList.filter(emp => emp.status === 'Leave').length;
    const employeesPresent = totalEmployees - employeesOnLeave;

    // Group by department for better organization
    const departmentWiseStatus = employeeStatusList.reduce((acc, employee) => {
      const deptName = employee.department.name;
      if (!acc[deptName]) {
        acc[deptName] = {
          departmentId: employee.department.id,
          departmentName: deptName,
          employees: [],
          summary: {
            total: 0,
            present: 0,
            onLeave: 0,
          },
        };
      }
      
      acc[deptName].employees.push(employee);
      acc[deptName].summary.total++;
      if (employee.status === 'Leave') {
        acc[deptName].summary.onLeave++;
      } else {
        acc[deptName].summary.present++;
      }
      
      return acc;
    }, {} as any);

    res.json({
      date: today.toISOString().split('T')[0], // YYYY-MM-DD format
      summary: {
        totalEmployees,
        employeesPresent,
        employeesOnLeave,
        presentPercentage: totalEmployees > 0 ? Math.round((employeesPresent / totalEmployees) * 100) : 0,
        leavePercentage: totalEmployees > 0 ? Math.round((employeesOnLeave / totalEmployees) * 100) : 0,
      },
      departmentWise: Object.values(departmentWiseStatus),
      allEmployees: employeeStatusList,
    });
  } catch (error) {
    next(error);
  }
};
