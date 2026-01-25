import { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { AuthRequest } from '../middleware/auth.middleware';
import { AppError } from '../middleware/errorHandler';

const prisma = new PrismaClient();

export const getAllSalaryMasters = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const salaryStructures = await prisma.salaryStructure.findMany({
      where: { isActive: true },
      include: {
        grade: true,
        user: {
          select: {
            id: true,
            name: true,
            email: true,
          },
        },
        allowances: {
          orderBy: { name: 'asc' },
        },
      },
      orderBy: { effectiveAt: 'desc' },
    });
    res.json(salaryStructures);
  } catch (error) {
    next(error);
  }
};

export const createSalaryMaster = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { gradeId, userId, basic, effectiveAt, isActive, allowances } = req.body;

    // Determine gradeId - use provided or get lowest grade
    let finalGradeId: number;
    if (gradeId) {
      const grade = await prisma.grades.findUnique({
        where: { id: parseInt(gradeId) },
      });
      if (!grade) {
        return next(new AppError('Grade not found', 404));
      }
      finalGradeId = parseInt(gradeId);
    } else {
      const lowestGrade = await prisma.grades.findFirst({
        orderBy: { id: 'asc' },
      });
      if (!lowestGrade) {
        return next(new AppError('No grades found in the system', 404));
      }
      finalGradeId = lowestGrade.id;
    }

    // Verify user exists if userId is provided
    if (userId) {
      const user = await prisma.user.findUnique({
        where: { id: parseInt(userId) },
      });
      if (!user) {
        return next(new AppError('User not found', 404));
      }
    }

    const result = await prisma.$transaction(async (tx) => {
      // Create salary structure
      const salaryStructure = await tx.salaryStructure.create({
        data: {
          gradeId: finalGradeId,
          userId: userId ? parseInt(userId) : null,
          basic: parseFloat(basic),
          effectiveAt: new Date(effectiveAt),
          isActive: isActive ?? true,
        },
      });

      // Create allowances if provided
      if (allowances && Array.isArray(allowances)) {
        await tx.allowance.createMany({
          data: allowances.map((allowance: any) => ({
            salaryStructureId: salaryStructure.id,
            name: allowance.name,
            amount: parseFloat(allowance.amount),
            isPercentage: Boolean(allowance.isPercentage),
          })),
        });
      }

      return salaryStructure;
    });

    // Fetch the complete salary structure with allowances
    const salaryStructure = await prisma.salaryStructure.findUnique({
      where: { id: result.id },
      include: {
        grade: true,
        user: {
          select: {
            id: true,
            name: true,
            email: true,
          },
        },
        allowances: {
          orderBy: { name: 'asc' },
        },
      },
    });

    res.status(201).json(salaryStructure);
  } catch (error) {
    next(error);
  }
};

export const updateSalaryMaster = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const idStr = Array.isArray(id) ? id[0] : id;
    const updateData = req.body;

    const salaryStructure = await prisma.salaryStructure.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!salaryStructure) {
      return next(new AppError(`Salary structure with ID ${idStr} not found`, 404));
    }

    const result = await prisma.$transaction(async (tx) => {
      const data: any = {};
      
      if (updateData.gradeId) {
        const grade = await tx.grades.findUnique({
          where: { id: parseInt(updateData.gradeId) },
        });
        if (!grade) {
          throw new AppError('Grade not found', 404);
        }
        data.gradeId = parseInt(updateData.gradeId);
      }
      
      if (updateData.userId !== undefined) {
        if (updateData.userId === null) {
          data.userId = null;
        } else {
          const user = await tx.user.findUnique({
            where: { id: parseInt(updateData.userId) },
          });
          if (!user) {
            throw new AppError('User not found', 404);
          }
          data.userId = parseInt(updateData.userId);
        }
      }
      
      if (updateData.basic !== undefined) data.basic = parseFloat(updateData.basic);
      if (updateData.effectiveAt) data.effectiveAt = new Date(updateData.effectiveAt);
      if (updateData.isActive !== undefined) data.isActive = updateData.isActive;

      const updated = await tx.salaryStructure.update({
        where: { id: parseInt(idStr) },
        data,
      });

      // Update allowances if provided
      if (updateData.allowances && Array.isArray(updateData.allowances)) {
        // Deactivate existing allowances by deleting them
        await tx.allowance.deleteMany({
          where: { salaryStructureId: parseInt(idStr) },
        });

        // Create new allowances
        await tx.allowance.createMany({
          data: updateData.allowances.map((allowance: any) => ({
            salaryStructureId: parseInt(idStr),
            name: allowance.name,
            amount: parseFloat(allowance.amount),
            isPercentage: Boolean(allowance.isPercentage),
          })),
        });
      }

      return updated;
    });

    // Fetch the complete updated salary structure with allowances
    const updated = await prisma.salaryStructure.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        grade: true,
        user: {
          select: {
            id: true,
            name: true,
            email: true,
          },
        },
        allowances: {
          orderBy: { name: 'asc' },
        },
      },
    });

    res.json(updated);
  } catch (error) {
    next(error);
  }
};

export const generateSlip = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { userId } = req.params;
    const userIdStr = Array.isArray(userId) ? userId[0] : userId;
    const userIdInt = parseInt(userIdStr);
    const { month, year } = req.body;

    const user = await prisma.user.findUnique({
      where: { id: userIdInt },
      include: {
        designation: true,
        department: true,
      },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    const existing = await prisma.salarySlip.findFirst({
      where: {
        userId: userIdInt,
        month: parseInt(month),
        year: parseInt(year),
      },
    });

    if (existing) {
      return next(
        new AppError(
          `Salary slip for ${month}/${year} already exists`,
          400,
        ),
      );
    }

    // First, try to find user-specific salary structure
    let salaryStructure = await prisma.salaryStructure.findFirst({
      where: {
        userId: userIdInt,
        isActive: true,
      },
      include: {
        allowances: true,
        grade: true,
      },
      orderBy: { effectiveAt: 'desc' },
    });

    // If no user-specific structure, fall back to grade-based template
    if (!salaryStructure) {
      salaryStructure = await prisma.salaryStructure.findFirst({
        where: {
          grade: { name: user.designation.scale },
          userId: null,
          isActive: true,
        },
        include: {
          allowances: true,
          grade: true,
        },
        orderBy: { effectiveAt: 'desc' },
      });
    }

    if (!salaryStructure) {
      return next(
        new AppError(
          `No active salary structure found for user or grade ${user.designation.scale}`,
          404,
        ),
      );
    }

    const basic = salaryStructure.basic.toNumber();

    // Calculate deductions from SalaryDeduction table
    const salaryDeductions = await prisma.salaryDeduction.findMany();
    let deductions = 0;
    const deductionDetails: Array<{ name: string; amount: number; isPercentage: boolean }> = [];
    
    for (const deduction of salaryDeductions) {
      let amount = deduction.amount.toNumber();
      if (deduction.isPercentage) {
        amount = (basic * amount) / 100;
      }
      deductions += amount;
      deductionDetails.push({
        name: deduction.name,
        amount,
        isPercentage: deduction.isPercentage,
      });
    }

    // Calculate allowances
    let totalAllowances = 0;
    const allowanceDetails: Array<{ allowanceId: number; amount: number }> = [];

    for (const allowance of salaryStructure.allowances) {
      let amount = allowance.amount.toNumber();
      
      // If it's a percentage, calculate based on basic salary
      if (allowance.isPercentage) {
        amount = (basic * amount) / 100;
      }
      
      totalAllowances += amount;
      allowanceDetails.push({
        allowanceId: allowance.id,
        amount,
      });
    }

    const netPay = basic + totalAllowances - deductions;

    // Create salary slip record with allowances
    const result = await prisma.$transaction(async (tx) => {
      const slip = await tx.salarySlip.create({
        data: {
          userId: userIdInt,
          salaryMasterId: salaryStructure.id,
          month: parseInt(month),
          year: parseInt(year),
          basic,
          totalAllowances,
          deductions,
          netPay,
        },
      });

      // Create allowance details for this slip
      if (allowanceDetails.length > 0) {
        await tx.salarySlipAllowance.createMany({
          data: allowanceDetails.map(detail => ({
            salarySlipId: slip.id,
            allowanceId: detail.allowanceId,
            amount: detail.amount,
          })),
        });
      }

      return slip;
    });

    // Fetch the complete slip with allowances
    const slip = await prisma.salarySlip.findUnique({
      where: { id: result.id },
      include: {
        user: {
          select: {
            id: true,
            name: true,
          },
        },
        allowances: {
          include: {
            allowance: {
              select: {
                id: true,
                name: true,
                isPercentage: true,
              },
            },
          },
        },
      },
    });

    res.status(201).json(slip);
  } catch (error) {
    next(error);
  }
};

export const getSlips = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { userId } = req.params;
    const userIdStr = Array.isArray(userId) ? userId[0] : userId;
    const userIdInt = parseInt(userIdStr);

    const user = await prisma.user.findUnique({
      where: { id: userIdInt },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    const slips = await prisma.salarySlip.findMany({
      where: { userId: userIdInt },
      include: {
        salaryMaster: {
          include: {
            grade: true,
          },
        },
        allowances: {
          include: {
            allowance: {
              select: {
                id: true,
                name: true,
                isPercentage: true,
              },
            },
          },
        },
      },
      orderBy: [{ year: 'desc' }, { month: 'desc' }],
    });

    res.json(slips);
  } catch (error) {
    next(error);
  }
};
