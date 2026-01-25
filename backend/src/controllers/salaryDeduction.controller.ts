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
    const { salaryStructureId, type, name, amount, isPercentage } = req.body;

    // Verify salary structure exists
    const salaryStructure = await prisma.salaryStructure.findUnique({
      where: { id: parseInt(salaryStructureId) },
    });

    if (!salaryStructure) {
      return next(new AppError('Salary structure not found', 404));
    }

    const deduction = await prisma.salaryDeduction.create({
      data: {
        salaryStructureId: parseInt(salaryStructureId),
        type,
        name,
        amount: parseFloat(amount),
        isPercentage: Boolean(isPercentage ?? false),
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

// Get deductions by user ID
export const getByUserId = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { userId } = req.params;
    const idStr = Array.isArray(userId) ? userId[0] : userId;

    const user = await prisma.user.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!user) {
      return next(new AppError(`User with ID ${idStr} not found`, 404));
    }

    // Find the active salary structure for this user
    const salaryStructure = await prisma.salaryStructure.findFirst({
      where: {
        userId: parseInt(idStr),
        isActive: true,
      },
      include: {
        deductions: {
          orderBy: [{ type: 'asc' }, { name: 'asc' }],
        },
        grade: true,
      },
    });

    if (!salaryStructure) {
      return res.json({
        userId: parseInt(idStr),
        salaryStructure: null,
        deductions: [],
      });
    }

    res.json({
      userId: parseInt(idStr),
      salaryStructure: {
        id: salaryStructure.id,
        basic: salaryStructure.basic,
        grade: salaryStructure.grade,
        effectiveAt: salaryStructure.effectiveAt,
      },
      deductions: salaryStructure.deductions,
    });
  } catch (error) {
    next(error);
  }
};

// Set deductions for a user (creates or updates salary structure)
export const setByUserId = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { userId } = req.params;
    const idStr = Array.isArray(userId) ? userId[0] : userId;
    const { deductions, basic, gradeId } = req.body;

    const user = await prisma.user.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!user) {
      return next(new AppError(`User with ID ${idStr} not found`, 404));
    }

    // Find or create salary structure for user
    let salaryStructure = await prisma.salaryStructure.findFirst({
      where: {
        userId: parseInt(idStr),
        isActive: true,
      },
    });

    const result = await prisma.$transaction(async (tx) => {
      if (!salaryStructure) {
        // Create new salary structure with provided or default values
        let finalGradeId = gradeId ? parseInt(gradeId) : null;
        let finalBasic = basic ? parseFloat(basic) : 50000;

        // If no gradeId provided, get the lowest grade
        if (!finalGradeId) {
          const lowestGrade = await tx.grades.findFirst({
            orderBy: { id: 'asc' },
          });
          if (!lowestGrade) {
            throw new AppError('No grades found in the system', 404);
          }
          finalGradeId = lowestGrade.id;
        } else {
          const grade = await tx.grades.findUnique({
            where: { id: finalGradeId },
          });
          if (!grade) {
            throw new AppError('Grade not found', 404);
          }
        }

        salaryStructure = await tx.salaryStructure.create({
          data: {
            userId: parseInt(idStr),
            gradeId: finalGradeId,
            basic: finalBasic,
            effectiveAt: new Date(),
            isActive: true,
          },
        });
      } else {
        // Update basic if provided
        if (basic !== undefined) {
          const updateData: any = { basic: parseFloat(basic) };
          if (gradeId) {
            const grade = await tx.grades.findUnique({
              where: { id: parseInt(gradeId) },
            });
            if (!grade) {
              throw new AppError('Grade not found', 404);
            }
            updateData.gradeId = parseInt(gradeId);
          }
          salaryStructure = await tx.salaryStructure.update({
            where: { id: salaryStructure.id },
            data: updateData,
          });
        }
      }

      // Delete existing deductions and create new ones
      await tx.salaryDeduction.deleteMany({
        where: { salaryStructureId: salaryStructure.id },
      });

      if (deductions && Array.isArray(deductions) && deductions.length > 0) {
        await tx.salaryDeduction.createMany({
          data: deductions.map((deduction: any) => ({
            salaryStructureId: salaryStructure!.id,
            type: deduction.type,
            name: deduction.name,
            amount: parseFloat(deduction.amount),
            isPercentage: Boolean(deduction.isPercentage ?? false),
          })),
        });
      }

      return salaryStructure;
    });

    // Fetch the complete updated data
    const updatedStructure = await prisma.salaryStructure.findUnique({
      where: { id: result.id },
      include: {
        deductions: {
          orderBy: [{ type: 'asc' }, { name: 'asc' }],
        },
        grade: true,
      },
    });

    res.status(201).json({
      userId: parseInt(idStr),
      salaryStructure: {
        id: updatedStructure?.id,
        basic: updatedStructure?.basic,
        grade: updatedStructure?.grade,
        effectiveAt: updatedStructure?.effectiveAt,
      },
      deductions: updatedStructure?.deductions ?? [],
    });
  } catch (error) {
    next(error);
  }
};
