import { Request, Response, NextFunction } from 'express';
import { PrismaClient, User } from '@prisma/client';
import * as bcrypt from 'bcrypt';
import { AuthRequest } from '../middleware/auth.middleware';
import { AppError } from '../middleware/errorHandler';

const prisma = new PrismaClient();

export const getAll = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const limit = parseInt(req.query.limit as string) || 10;
    const offset = parseInt(req.query.offset as string) || 0;
    const q = req.query.q as string;
    const departmentId = req.query.departmentId as string;
    const designationId = req.query.designationId as string;

    const where: any = {};

    if (q) {
      where.OR = [
        { name: { contains: q, mode: 'insensitive' } },
        { cnic: { contains: q, mode: 'insensitive' } },
      ];
      // If q is a number, also search by id
      const qNum = parseInt(q);
      if (!isNaN(qNum)) {
        where.OR.push({ id: qNum });
      }
    }

    if (departmentId) {
      where.departmentId = parseInt(departmentId);
    }

    if (designationId) {
      where.designationId = designationId;
    }

    const [employees, total] = await Promise.all([
      prisma.employee.findMany({
        where,
        include: {
          department: true,
          designation: true,
          user: {
            select: {
              id: true,
              email: true,
              status: true,
            },
          },
        },
        take: limit,
        skip: offset,
        orderBy: { id: 'asc' },
      }),
      prisma.employee.count({ where }),
    ]);

    res.json({
      data: employees,
      total,
      limit,
      offset,
    });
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

    const employee = await prisma.employee.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        department: true,
        designation: true,
        user: {
          select: {
            id: true,
            email: true,
            status: true,
          },
        },
        history: {
          include: {
            designation: true,
          },
          orderBy: { promotionDate: 'desc' },
        },
      },
    });

    if (!employee) {
      return next(new AppError(`Employee with ID ${idStr} not found`, 404));
    }

    res.json(employee);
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
      name,
      fatherName,
      gender,
      designationId,
      departmentId,
      domicile,
      cnic,
      dateOfBirth,
      dateOfJoining,
      dateOfLeaving,
      retirementDate,
      qualification,
      researchPaper,
      experience,
      mobileNumber,
      address,
      employeeStatus,
      status,
      role,
      email,
      password,
    } = req.body;

    const [department, designation] = await Promise.all([
      prisma.department.findUnique({
        where: { id: parseInt(departmentId) },
      }),
      prisma.designation.findUnique({
        where: { id: parseInt(designationId) },
      }),
    ]);

    if (!department) {
      return next(new AppError('Department not found', 404));
    }

    if (!designation) {
      return next(new AppError('Designation not found', 404));
    }

    const result = await prisma.$transaction(async (tx: PrismaClient) => {
      let user: User | null = null;

      if (email && password) {
        const hashedPassword = await bcrypt.hash(password, 10);
        user = await tx.user.create({
          data: {
            email,
            password: hashedPassword,
            role,
            status: 'Active',
          },
        });

        if (!user) return next(new AppError('Failed to create user', 500));
      }


      const employee = await tx.employee.create({
        data: {
          name,
          fatherName,
          gender,
          designationId: parseInt(designationId),
          departmentId: parseInt(departmentId),
          domicile,
          cnic,
          dateOfBirth: dateOfBirth ? new Date(dateOfBirth) : null,
          dateOfJoining: dateOfJoining ? new Date(dateOfJoining) : null,
          dateOfLeaving: dateOfLeaving ? new Date(dateOfLeaving) : null,
          retirementDate: retirementDate ? new Date(retirementDate) : null,
          qualification,
          researchPaper,
          experience,
          mobileNumber,
          address,
          employeeStatus,
          status,
          role,
          userId: user ? user.id : null,
        },
      });

      await tx.designationHistory.create({
        data: {
          employeeId: employee.id,
          designationId: parseInt(designationId),
          scale: designation.scale,
          promotionDate: employee.dateOfJoining || new Date(),
          isCurrent: true,
        },
      });

      return employee;
    });

    if (!result) return next(new AppError('Failed to create employee', 500));

    const employee = await prisma.employee.findUnique({
      where: { id: result.id },
      include: {
        department: true,
        designation: true,
        user: true,
        history: true,
      },
    });

    res.status(201).json(employee);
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

    const employee = await prisma.employee.findUnique({
      where: { id: parseInt(idStr) },
      include: { designation: true },
    });

    if (!employee) {
      return next(new AppError(`Employee with ID ${idStr} not found`, 404));
    }

    await prisma.$transaction(async (tx: PrismaClient) => {
      const data: any = {};

      if (updateData.name) data.name = updateData.name;
      if (updateData.fatherName) data.fatherName = updateData.fatherName;
      if (updateData.gender) data.gender = updateData.gender;
      if (updateData.domicile) data.domicile = updateData.domicile;
      if (updateData.cnic) data.cnic = updateData.cnic;
      if (updateData.dateOfBirth) data.dateOfBirth = new Date(updateData.dateOfBirth);
      if (updateData.dateOfJoining) data.dateOfJoining = new Date(updateData.dateOfJoining);
      if (updateData.dateOfLeaving) data.dateOfLeaving = new Date(updateData.dateOfLeaving);
      if (updateData.retirementDate) data.retirementDate = new Date(updateData.retirementDate);
      if (updateData.qualification) data.qualification = updateData.qualification;
      if (updateData.researchPaper) data.researchPaper = updateData.researchPaper;
      if (updateData.experience) data.experience = updateData.experience;
      if (updateData.mobileNumber) data.mobileNumber = updateData.mobileNumber;
      if (updateData.address) data.address = updateData.address;
      if (updateData.employeeStatus) data.employeeStatus = updateData.employeeStatus;
      if (updateData.status) data.status = updateData.status;
      if (updateData.role) data.role = updateData.role;

      if (updateData.departmentId) {
        const department = await tx.department.findUnique({
          where: { id: parseInt(updateData.departmentId) },
        });
        if (!department) {
          throw new AppError('Department not found', 404);
        }
        data.departmentId = parseInt(updateData.departmentId);
      }

      if (updateData.designationId) {
        const newDesignation = await tx.designation.findUnique({
          where: { id: updateData.designationId },
        });
        if (!newDesignation) {
          throw new AppError('Designation not found', 404);
        }

        await tx.designationHistory.updateMany({
          where: {
            employeeId: parseInt(idStr),
            isCurrent: true,
          },
          data: {
            isCurrent: false,
          },
        });

        await tx.designationHistory.create({
          data: {
            employeeId: parseInt(idStr),
            designationId: updateData.designationId,
            scale: newDesignation.scale,
            promotionDate: new Date(),
            isCurrent: true,
          },
        });

        data.designationId = updateData.designationId;
      }

      await tx.employee.update({
        where: { id: parseInt(idStr) },
        data,
      });
    });

    const updated = await prisma.employee.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        department: true,
        designation: true,
        user: true,
        history: true,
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

    const employee = await prisma.employee.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!employee) {
      return next(new AppError(`Employee with ID ${idStr} not found`, 404));
    }

    await prisma.employee.delete({
      where: { id: parseInt(idStr) },
    });

    res.json({ message: 'Employee deleted successfully' });
  } catch (error) {
    next(error);
  }
};

