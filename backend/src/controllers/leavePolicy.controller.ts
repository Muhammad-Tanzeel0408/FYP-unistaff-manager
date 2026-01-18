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

export const getOne = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const idStr = Array.isArray(id) ? id[0] : id;
    
    const policy = await prisma.leavePolicy.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        leaveType: {
          select: {
            id: true,
            name: true,
          },
        },
      },
    });

    if (!policy) {
      return next(new AppError(`Leave policy with ID ${idStr} not found`, 404));
    }

    res.json(policy);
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
    const {
      leaveTypeId,
      noOfDays,
      eligibility,
      description,
      departmentType,
      isForMale,
      isForFemale,
      canBeShortLeave,
      canBeFullLeave,
      isFullPaid,
      isHalfPaid,
    } = req.body;

    // Verify leave type exists
    const leaveType = await prisma.leaveType.findUnique({
      where: { id: parseInt(leaveTypeId) },
    });

    if (!leaveType) {
      return next(new AppError('Leave type not found', 404));
    }

    const policy = await prisma.leavePolicy.create({
      data: {
        leaveTypeId: parseInt(leaveTypeId),
        noOfDays: parseInt(noOfDays),
        eligibility,
        description,
        departmentType,
        isForMale: Boolean(isForMale),
        isForFemale: Boolean(isForFemale),
        canBeShortLeave: Boolean(canBeShortLeave),
        canBeFullLeave: Boolean(canBeFullLeave),
        isFullPaid: Boolean(isFullPaid),
        isHalfPaid: Boolean(isHalfPaid),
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

    res.status(201).json(policy);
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
    const updateData = req.body;

    const policy = await prisma.leavePolicy.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!policy) {
      return next(new AppError(`Leave policy with ID ${idStr} not found`, 404));
    }

    const data: any = {};
    
    if (updateData.leaveTypeId) {
      const leaveType = await prisma.leaveType.findUnique({
        where: { id: parseInt(updateData.leaveTypeId) },
      });
      if (!leaveType) {
        return next(new AppError('Leave type not found', 404));
      }
      data.leaveTypeId = parseInt(updateData.leaveTypeId);
    }

    if (updateData.noOfDays !== undefined) data.noOfDays = parseInt(updateData.noOfDays);
    if (updateData.eligibility) data.eligibility = updateData.eligibility;
    if (updateData.description !== undefined) data.description = updateData.description;
    if (updateData.departmentType) data.departmentType = updateData.departmentType;
    if (updateData.isForMale !== undefined) data.isForMale = Boolean(updateData.isForMale);
    if (updateData.isForFemale !== undefined) data.isForFemale = Boolean(updateData.isForFemale);
    if (updateData.canBeShortLeave !== undefined) data.canBeShortLeave = Boolean(updateData.canBeShortLeave);
    if (updateData.canBeFullLeave !== undefined) data.canBeFullLeave = Boolean(updateData.canBeFullLeave);
    if (updateData.isFullPaid !== undefined) data.isFullPaid = Boolean(updateData.isFullPaid);
    if (updateData.isHalfPaid !== undefined) data.isHalfPaid = Boolean(updateData.isHalfPaid);

    const updated = await prisma.leavePolicy.update({
      where: { id: parseInt(idStr) },
      data,
      include: {
        leaveType: {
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

export const remove = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const idStr = Array.isArray(id) ? id[0] : id;

    const policy = await prisma.leavePolicy.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!policy) {
      return next(new AppError(`Leave policy with ID ${idStr} not found`, 404));
    }

    await prisma.leavePolicy.delete({
      where: { id: parseInt(idStr) },
    });

    res.json({ message: 'Leave policy deleted successfully' });
  } catch (error) {
    next(error);
  }
};