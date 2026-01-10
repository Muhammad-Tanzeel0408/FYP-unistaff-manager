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
    const designations = await prisma.designation.findMany({
      orderBy: { name: 'asc' },
    });
    res.json(designations);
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
    const designation = await prisma.designation.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        employees: {
          select: {
            id: true,
            name: true,
            employeeStatus: true,
          },
        },
        history: {
          include: {
            employee: {
              select: {
                id: true,
                name: true,
              },
            },
          },
          orderBy: { promotionDate: 'desc' },
        },
      },
    });

    if (!designation) {
      return next(new AppError(`Designation with ID ${idStr} not found`, 404));
    }

    res.json(designation);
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
    const { id, name, scale, status } = req.body;

    const existing = await prisma.designation.findUnique({
      where: { id },
    });

    if (existing) {
      return next(new AppError(`Designation with ID ${id} already exists`, 409));
    }

    const existingName = await prisma.designation.findUnique({
      where: { name },
    });

    if (existingName) {
      return next(new AppError(`Designation with name ${name} already exists`, 409));
    }

    const designation = await prisma.designation.create({
      data: { id, name, scale, status },
    });

    res.status(201).json(designation);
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
    const { name, scale, status } = req.body;

    const designation = await prisma.designation.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!designation) {
      return next(new AppError(`Designation with ID ${id} not found`, 404));
    }

    if (name && name !== designation.name) {
      const existing = await prisma.designation.findUnique({
        where: { name },
      });

      if (existing) {
        return next(new AppError(`Designation with name ${name} already exists`, 409));
      }
    }

    const updated = await prisma.designation.update({
      where: { id: parseInt(idStr) },
      data: { name, scale, status },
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
    const designation = await prisma.designation.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!designation) {
      return next(new AppError(`Designation with ID ${idStr} not found`, 404));
    }

    await prisma.designation.delete({
      where: { id: parseInt(idStr) },
    });

    res.json({ message: 'Designation deleted successfully' });
  } catch (error) {
    next(error);
  }
};

