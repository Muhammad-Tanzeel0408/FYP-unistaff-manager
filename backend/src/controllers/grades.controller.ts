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
    const grades = await prisma.grades.findMany({
      orderBy: { name: 'asc' },
    });
    res.json(grades);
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
    
    const grade = await prisma.grades.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        salaryStructures: {
          where: { isActive: true },
          include: {
            user: {
              select: {
                id: true,
                name: true,
                email: true,
              },
            },
          },
        },
      },
    });

    if (!grade) {
      return next(new AppError(`Grade with ID ${idStr} not found`, 404));
    }

    res.json(grade);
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

    // Check if grade with same name exists
    const existing = await prisma.grades.findUnique({
      where: { name },
    });

    if (existing) {
      return next(new AppError('Grade with this name already exists', 400));
    }

    const grade = await prisma.grades.create({
      data: { name },
    });

    res.status(201).json(grade);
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

    const grade = await prisma.grades.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!grade) {
      return next(new AppError(`Grade with ID ${idStr} not found`, 404));
    }

    // Check if another grade with same name exists
    if (name) {
      const existing = await prisma.grades.findFirst({
        where: { 
          name,
          NOT: { id: parseInt(idStr) },
        },
      });

      if (existing) {
        return next(new AppError('Grade with this name already exists', 400));
      }
    }

    const updated = await prisma.grades.update({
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

    const grade = await prisma.grades.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        salaryStructures: true,
      },
    });

    if (!grade) {
      return next(new AppError(`Grade with ID ${idStr} not found`, 404));
    }

    // Check if grade is in use
    if (grade.salaryStructures.length > 0) {
      return next(new AppError('Cannot delete grade that is in use by salary structures', 400));
    }

    await prisma.grades.delete({
      where: { id: parseInt(idStr) },
    });

    res.json({ message: 'Grade deleted successfully' });
  } catch (error) {
    next(error);
  }
};
