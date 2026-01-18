import { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { AppError } from '../middleware/errorHandler';

const prisma = new PrismaClient();

export const getAll = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const leaveTypes = await prisma.leaveType.findMany({
      include: {
        leavePolicies: {
          select: {
            id: true,
            noOfDays: true,
            eligibility: true,
            departmentType: true,
            isForMale: true,
            isForFemale: true,
            canBeShortLeave: true,
            canBeFullLeave: true,
            isFullPaid: true,
            isHalfPaid: true,
          },
        },
      },
      orderBy: { name: 'asc' },
    });
    res.json(leaveTypes);
  } catch (error) {
    next(error);
  }
};

export const getOne = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const idStr = Array.isArray(id) ? id[0] : id;
    
    const leaveType = await prisma.leaveType.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        leavePolicies: true,
        leaves: {
          select: {
            id: true,
            userId: true,
            fromDate: true,
            toDate: true,
            status: true,
            user: {
              select: {
                id: true,
                name: true,
              },
            },
          },
          orderBy: { appliedAt: 'desc' },
          take: 10,
        },
      },
    });

    if (!leaveType) {
      return next(new AppError(`Leave type with ID ${idStr} not found`, 404));
    }

    res.json(leaveType);
  } catch (error) {
    next(error);
  }
};

export const create = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { name } = req.body;

    const existing = await prisma.leaveType.findUnique({
      where: { name },
    });

    if (existing) {
      return next(new AppError(`Leave type with name ${name} already exists`, 409));
    }

    const leaveType = await prisma.leaveType.create({
      data: { name },
    });

    res.status(201).json(leaveType);
  } catch (error) {
    next(error);
  }
};

export const update = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const idStr = Array.isArray(id) ? id[0] : id;
    const { name } = req.body;

    const leaveType = await prisma.leaveType.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!leaveType) {
      return next(new AppError(`Leave type with ID ${idStr} not found`, 404));
    }

    if (name && name !== leaveType.name) {
      const existing = await prisma.leaveType.findUnique({
        where: { name },
      });

      if (existing) {
        return next(new AppError(`Leave type with name ${name} already exists`, 409));
      }
    }

    const updated = await prisma.leaveType.update({
      where: { id: parseInt(idStr) },
      data: { name },
    });

    res.json(updated);
  } catch (error) {
    next(error);
  }
};

export const remove = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const idStr = Array.isArray(id) ? id[0] : id;

    const leaveType = await prisma.leaveType.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!leaveType) {
      return next(new AppError(`Leave type with ID ${idStr} not found`, 404));
    }

    // Check if there are any leave requests using this type
    const leaveCount = await prisma.leaveRequest.count({
      where: { leaveTypeId: parseInt(idStr) },
    });

    if (leaveCount > 0) {
      return next(new AppError('Cannot delete leave type that has associated leave requests', 400));
    }

    await prisma.leaveType.delete({
      where: { id: parseInt(idStr) },
    });

    res.json({ message: 'Leave type deleted successfully' });
  } catch (error) {
    next(error);
  }
};