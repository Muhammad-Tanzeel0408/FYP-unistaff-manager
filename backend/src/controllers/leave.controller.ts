import { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { AuthRequest } from '../middleware/auth.middleware';
import { AppError } from '../middleware/errorHandler';
import { uploadFile } from '../utils/supabase.util';

const prisma = new PrismaClient();

// Define approval flows based on role
const getApprovalFlow = (role: string): string[] => {
  switch (role) {
    case 'Teacher':
      return ['HOD', 'IC', 'VC', 'HR'];
    case 'HOD':
    case 'Registrar':
      return ['IC', 'VC', 'HR'];
    case 'IC':
    case 'VC':
      return ['HR'];
    case 'HR':
      return []; // HR doesn't need approval
    default:
      // Administrative Staff (anyone not in the above categories)
      return ['HOD', 'Registrar', 'IC', 'VC', 'HR'];
  }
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

const getUsersByRole = async (role: string): Promise<number[]> => {
  const users = await prisma.user.findMany({
    where: {
      role,
      status: 'Active',
    },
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
    const { userId, type, fromDate, toDate, reason } = req.body;
    const userIdStr = Array.isArray(userId) ? userId[0] : userId;
    const userIdInt = parseInt(userIdStr);
    const file = req.file;

    const user = await prisma.user.findUnique({
      where: { id: userIdInt },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    const from = new Date(fromDate);
    const to = new Date(toDate);

    if (from > to) {
      return next(new AppError('fromDate must be before or equal to toDate', 400));
    }

    let attachmentPath: string | null = null;

    if (file) {
      const bucket = process.env.SUPABASE_BUCKET_PROFILES || 'profiles';
      const extension = file.originalname.split('.').pop();
      const filename = `leave-${Date.now()}.${extension}`;
      const path = `leaves/${userIdInt}/${filename}`;

      const { path: storagePath, error } = await uploadFile(bucket, path, file);

      if (error) {
        return next(new AppError(`File upload failed: ${error.message}`, 400));
      }

      attachmentPath = storagePath;
    }

    // Determine approval flow based on user role
    const approvalFlow = getApprovalFlow(user.role);
    const firstApprover = approvalFlow.length > 0 ? approvalFlow[0] : null;

    const leave = await prisma.leaveRequest.create({
      data: {
        userId: userIdInt,
        type,
        fromDate: from,
        toDate: to,
        reason,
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
      },
    });

    // Create notifications for the first approver(s)
    if (firstApprover) {
      const approverIds = await getUsersByRole(firstApprover);
      for (const approverId of approverIds) {
        await createNotification(
          approverId,
          'New Leave Request',
          `${user.name} has applied for ${type} leave from ${from.toLocaleDateString()} to ${to.toLocaleDateString()}`,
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
      where.currentApprover = req.user!.role;
      where.status = 'Pending';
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

    const leave = await prisma.leaveRequest.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        user: {
          include: {
            department: true,
            designation: true,
          },
        },
      },
    });

    if (!leave) {
      return next(new AppError(`Leave request with ID ${id} not found`, 404));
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
    const { reviewComments } = req.body;

    const leave = await prisma.leaveRequest.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        user: true,
      },
    });

    if (!leave) {
      return next(new AppError(`Leave request with ID ${idStr} not found`, 404));
    }

    if (leave.status !== 'Pending') {
      return next(new AppError('Leave request is not pending', 400));
    }

    // Check if the current user has the right role to approve
    if (leave.currentApprover !== req.user!.role) {
      return next(new AppError(`Only ${leave.currentApprover} can approve this leave request at this stage`, 403));
    }

    // Get the approval flow for the leave applicant
    const approvalFlow = getApprovalFlow(leave.user.role);
    const nextApprover = getNextApprover(req.user!.role, approvalFlow);

    let newStatus = 'Pending';
    if (!nextApprover) {
      // This is the final approval
      newStatus = 'Approved';
    }

    const updated = await prisma.leaveRequest.update({
      where: { id: parseInt(idStr) },
      data: {
        status: newStatus,
        reviewedBy: req.user!.id,
        reviewComments: reviewComments || null,
        currentApprover: nextApprover,
      },
      include: {
        user: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    });

    // Create notifications
    if (nextApprover) {
      // Notify next approver(s)
      const approverIds = await getUsersByRole(nextApprover);
      for (const approverId of approverIds) {
        await createNotification(
          approverId,
          'Leave Request Pending Approval',
          `${leave.user.name}'s ${leave.type} leave request has been approved by ${req.user!.role} and is now pending your approval`,
        );
      }
    } else {
      // Notify the applicant that leave is fully approved
      await createNotification(
        leave.userId,
        'Leave Request Approved',
        `Your ${leave.type} leave request from ${leave.fromDate.toLocaleDateString()} to ${leave.toDate.toLocaleDateString()} has been fully approved`,
      );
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
    const { reviewComments } = req.body;

    const leave = await prisma.leaveRequest.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        user: true,
      },
    });

    if (!leave) {
      return next(new AppError(`Leave request with ID ${idStr} not found`, 404));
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

    const updated = await prisma.leaveRequest.update({
      where: { id: parseInt(idStr) },
      data: {
        status: 'Rejected',
        reviewedBy: req.user!.id,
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
      },
    });

    // Notify the applicant about rejection
    await createNotification(
      leave.userId,
      'Leave Request Rejected',
      `Your ${leave.type} leave request has been rejected by ${req.user!.role}. Reason: ${reviewComments}`,
    );

    res.json(updated);
  } catch (error) {
    next(error);
  }
};
