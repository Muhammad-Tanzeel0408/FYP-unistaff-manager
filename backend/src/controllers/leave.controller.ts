import { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { AuthRequest } from '../middleware/auth.middleware';
import { AppError } from '../middleware/errorHandler';
import { uploadFile } from '../utils/supabase.util';

const prisma = new PrismaClient();

export const create = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { employeeId, type, fromDate, toDate, reason } = req.body;
    const empIdStr = Array.isArray(employeeId) ? employeeId[0] : employeeId;
    const employeeIdInt = parseInt(empIdStr);
    const file = req.file;

    const employee = await prisma.employee.findUnique({
      where: { id: employeeIdInt },
    });

    if (!employee) {
      return next(new AppError('Employee not found', 404));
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
      const path = `leaves/${employeeIdInt}/${filename}`;

      const { path: storagePath, error } = await uploadFile(bucket, path, file);

      if (error) {
        return next(new AppError(`File upload failed: ${error.message}`, 400));
      }

      attachmentPath = storagePath;
    }

    const leave = await prisma.leaveRequest.create({
      data: {
        employeeId: employeeIdInt,
        type,
        fromDate: from,
        toDate: to,
        reason,
        attachmentPath,
      },
      include: {
        employee: {
          select: {
            id: true,
            name: true,
            department: true,
            designation: true,
          },
        },
      },
    });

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
    const employeeId = req.query.employeeId as string;
    const status = req.query.status as string;

    const where: any = {};

    if (req.user!.role === 'USER' && req.user!.employee) {
      where.employeeId = req.user!.employee.id;
    } else if (employeeId) {
      where.employeeId = parseInt(employeeId);
    }

    if (status) {
      where.status = status;
    }

    const [leaves, total] = await Promise.all([
      prisma.leaveRequest.findMany({
        where,
        include: {
          employee: {
            select: {
              id: true,
              name: true,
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
        employee: {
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

    if (req.user!.role === 'USER' && leave.employeeId !== req.user!.employee?.id) {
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
    });

    if (!leave) {
      return next(new AppError(`Leave request with ID ${idStr} not found`, 404));
    }

    if (leave.status !== 'Pending') {
      return next(new AppError('Leave request is not pending', 400));
    }

    const updated = await prisma.leaveRequest.update({
      where: { id: parseInt(idStr) },
      data: {
        status: 'Approved',
        reviewedBy: req.user!.id,
        reviewComments: reviewComments || null,
      },
      include: {
        employee: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    });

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
    });

    if (!leave) {
      return next(new AppError(`Leave request with ID ${idStr} not found`, 404));
    }

    if (leave.status !== 'Pending') {
      return next(new AppError('Leave request is not pending', 400));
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
      },
      include: {
        employee: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    });

    res.json(updated);
  } catch (error) {
    next(error);
  }
};

