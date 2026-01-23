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
    const deductions = await prisma.salaryDeduction.findMany({
      orderBy: [{ type: 'asc' }, { name: 'asc' }],
    });
    res.json(deductions);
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
    
    const deduction = await prisma.salaryDeduction.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!deduction) {
      return next(new AppError(`Salary deduction with ID ${idStr} not found`, 404));
    }

    res.json(deduction);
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
    const { type, name, amount, isPercentage } = req.body;

    const deduction = await prisma.salaryDeduction.create({
      data: {
        type,
        name,
        amount: parseFloat(amount),
        isPercentage: Boolean(isPercentage),
      },
    });

    res.status(201).json(deduction);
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

    const deduction = await prisma.salaryDeduction.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!deduction) {
      return next(new AppError(`Salary deduction with ID ${idStr} not found`, 404));
    }

    const data: any = {};
    if (updateData.type) data.type = updateData.type;
    if (updateData.name) data.name = updateData.name;
    if (updateData.amount !== undefined) data.amount = parseFloat(updateData.amount);
    if (updateData.isPercentage !== undefined) data.isPercentage = Boolean(updateData.isPercentage);

    const updated = await prisma.salaryDeduction.update({
      where: { id: parseInt(idStr) },
      data,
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

    const deduction = await prisma.salaryDeduction.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!deduction) {
      return next(new AppError(`Salary deduction with ID ${idStr} not found`, 404));
    }

    await prisma.salaryDeduction.delete({
      where: { id: parseInt(idStr) },
    });

    res.json({ message: 'Salary deduction deleted successfully' });
  } catch (error) {
    next(error);
  }
};
