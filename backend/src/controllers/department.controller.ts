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
    const departments = await prisma.department.findMany({
      orderBy: { name: 'asc' },
    });
    res.json(departments);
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
    const department = await prisma.department.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        employees: {
          select: {
            id: true,
            name: true,
            employeeStatus: true,
          },
        },
      },
    });

    if (!department) {
      return next(new AppError(`Department with ID ${idStr} not found`, 404));
    }

    res.json(department);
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
    const { name, type, status } = req.body;

    const existing = await prisma.department.findUnique({
      where: { name },
    });

    if (existing) {
      return next(new AppError(`Department with name ${name} already exists`, 409));
    }

    const department = await prisma.department.create({
      data: { name, type, status: status || 'Active' },
    });

    res.status(201).json(department);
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
    const { name, type, status } = req.body;

    const department = await prisma.department.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!department) {
      return next(new AppError(`Department with ID ${idStr} not found`, 404));
    }

    if (name && name !== department.name) {
      const existing = await prisma.department.findUnique({
        where: { name },
      });

      if (existing) {
        return next(new AppError(`Department with name ${name} already exists`, 409));
      }
    }

    const updated = await prisma.department.update({
      where: { id: parseInt(idStr) },
      data: { name, type, status },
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

    const department = await prisma.department.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!department) {
      return next(new AppError(`Department with ID ${idStr} not found`, 404));
    }

    await prisma.department.delete({
      where: { id: parseInt(idStr) },
    });

    res.json({ message: 'Department deleted successfully' });
  } catch (error) {
    next(error);
  }
};

