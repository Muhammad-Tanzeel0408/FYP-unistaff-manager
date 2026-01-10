import { Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { AuthRequest } from '../middleware/auth.middleware';
import { AppError } from '../middleware/errorHandler';

const prisma = new PrismaClient();

export const getMe = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const user = await prisma.user.findUnique({
      where: { id: req.user!.id },
      include: {
        employees: {
          include: {
            department: true,
            designation: true,
          },
        },
      },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    res.json(user);
  } catch (error) {
    next(error);
  }
};

export const updateProfile = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { name, fatherName, mobileNumber, address, email } = req.body;
    const userId = req.user!.id;

    const user = await prisma.user.findUnique({
      where: { id: userId },
      include: { employees: true },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    const updateData: any = {};
    if (email) updateData.email = email;

    if (user.employees && user.employees.length > 0) {
      const employee = user.employees[0];
      const employeeUpdate: any = {};
      if (name) employeeUpdate.name = name;
      if (fatherName) employeeUpdate.fatherName = fatherName;
      if (mobileNumber) employeeUpdate.mobileNumber = mobileNumber;
      if (address) employeeUpdate.address = address;

      await prisma.$transaction([
        ...(Object.keys(updateData).length > 0
          ? [prisma.user.update({ where: { id: userId }, data: updateData })]
          : []),
        ...(Object.keys(employeeUpdate).length > 0
          ? [
              prisma.employee.update({
                where: { id: employee.id },
                data: employeeUpdate,
              }),
            ]
          : []),
      ]);
    } else if (Object.keys(updateData).length > 0) {
      await prisma.user.update({
        where: { id: userId },
        data: updateData,
      });
    }

    const updatedUser = await prisma.user.findUnique({
      where: { id: userId },
      include: {
        employees: {
          include: {
            department: true,
            designation: true,
          },
        },
      },
    });

    res.json(updatedUser);
  } catch (error) {
    next(error);
  }
};

