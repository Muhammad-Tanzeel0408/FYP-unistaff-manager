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
    const { salaryStructureId } = req.query;
    
    const where: any = {};
    if (salaryStructureId) {
      where.salaryStructureId = parseInt(salaryStructureId as string);
    }

    const allowances = await prisma.allowance.findMany({
      where,
      include: {
        salaryStructure: {
          select: {
            id: true,
            grade: true,
            user: {
              select: {
                id: true,
                name: true,
              },
            },
          },
        },
      },
      orderBy: { name: 'asc' },
    });
    
    res.json(allowances);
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
    
    const allowance = await prisma.allowance.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        salaryStructure: {
          select: {
            id: true,
            grade: true,
            user: {
              select: {
                id: true,
                name: true,
              },
            },
          },
        },
      },
    });

    if (!allowance) {
      return next(new AppError(`Allowance with ID ${idStr} not found`, 404));
    }

    res.json(allowance);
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
    const { salaryStructureId, name, amount, isPercentage } = req.body;

    // Verify salary structure exists
    const salaryStructure = await prisma.salaryStructure.findUnique({
      where: { id: parseInt(salaryStructureId) },
    });

    if (!salaryStructure) {
      return next(new AppError('Salary structure not found', 404));
    }

    const allowance = await prisma.allowance.create({
      data: {
        salaryStructureId: parseInt(salaryStructureId),
        name,
        amount: parseFloat(amount),
        isPercentage: Boolean(isPercentage),
      },
      include: {
        salaryStructure: {
          select: {
            id: true,
            grade: true,
            user: {
              select: {
                id: true,
                name: true,
              },
            },
          },
        },
      },
    });

    res.status(201).json(allowance);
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

    const allowance = await prisma.allowance.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!allowance) {
      return next(new AppError(`Allowance with ID ${idStr} not found`, 404));
    }

    const data: any = {};
    
    if (updateData.salaryStructureId) {
      const salaryStructure = await prisma.salaryStructure.findUnique({
        where: { id: parseInt(updateData.salaryStructureId) },
      });
      if (!salaryStructure) {
        return next(new AppError('Salary structure not found', 404));
      }
      data.salaryStructureId = parseInt(updateData.salaryStructureId);
    }

    if (updateData.name) data.name = updateData.name;
    if (updateData.amount !== undefined) data.amount = parseFloat(updateData.amount);
    if (updateData.isPercentage !== undefined) data.isPercentage = Boolean(updateData.isPercentage);

    const updated = await prisma.allowance.update({
      where: { id: parseInt(idStr) },
      data,
      include: {
        salaryStructure: {
          select: {
            id: true,
            grade: true,
            user: {
              select: {
                id: true,
                name: true,
              },
            },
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

    const allowance = await prisma.allowance.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!allowance) {
      return next(new AppError(`Allowance with ID ${idStr} not found`, 404));
    }

    // Hard delete since we don't have isActive field
    await prisma.allowance.delete({
      where: { id: parseInt(idStr) },
    });

    res.json({ message: 'Allowance deleted successfully' });
  } catch (error) {
    next(error);
  }
};

export const getBySalaryStructure = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { salaryStructureId } = req.params;
    const idStr = Array.isArray(salaryStructureId) ? salaryStructureId[0] : salaryStructureId;

    const salaryStructure = await prisma.salaryStructure.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!salaryStructure) {
      return next(new AppError(`Salary structure with ID ${idStr} not found`, 404));
    }

    const allowances = await prisma.allowance.findMany({
      where: {
        salaryStructureId: parseInt(idStr),
      },
      orderBy: { name: 'asc' },
    });

    res.json(allowances);
  } catch (error) {
    next(error);
  }
};