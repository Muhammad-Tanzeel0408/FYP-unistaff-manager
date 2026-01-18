import { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import puppeteer from 'puppeteer';
import { AuthRequest } from '../middleware/auth.middleware';
import { AppError } from '../middleware/errorHandler';
import { uploadFile, getSignedUrl } from '../utils/supabase.util';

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
    const { grade, basic, deductions, effectiveAt, isActive, allowances } = req.body;

    const result = await prisma.$transaction(async (tx) => {
      // Create salary structure
      const salaryStructure = await tx.salaryStructure.create({
        data: {
          grade,
          basic: parseFloat(basic),
          deductions: parseFloat(deductions),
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
      if (updateData.grade) data.grade = updateData.grade;
      if (updateData.basic !== undefined) data.basic = parseFloat(updateData.basic);
      if (updateData.deductions !== undefined) data.deductions = parseFloat(updateData.deductions);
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

    const salaryStructure = await prisma.salaryStructure.findFirst({
      where: {
        grade: user.designation.scale,
        isActive: true,
      },
      include: {
        allowances: true,
      },
      orderBy: { effectiveAt: 'desc' },
    });

    if (!salaryStructure) {
      return next(
        new AppError(
          `No active salary structure found for grade ${user.designation.scale}`,
          404,
        ),
      );
    }

    const basic = salaryStructure.basic.toNumber();
    const deductions = salaryStructure.deductions.toNumber();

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

    // Generate PDF
    const pdfBuffer = await generatePdf(user, salaryStructure, month, year, {
      basic: basic,
      totalAllowances: totalAllowances,
      deductions: deductions,
      netPay: netPay,
      allowanceDetails: salaryStructure.allowances.map(a => ({
        name: a.name,
        amount: allowanceDetails.find(ad => ad.allowanceId === a.id)?.amount || 0,
        isPercentage: a.isPercentage,
      })),
    });

    // Upload to Supabase
    const bucket = process.env.SUPABASE_BUCKET_SLIPS || 'salary-slips';
    const filename = `${year}-${String(month).padStart(2, '0')}.pdf`;
    const path = `salary-slips/${userIdInt}/${filename}`;

    const file: Express.Multer.File = {
      fieldname: 'file',
      originalname: filename,
      encoding: '7bit',
      mimetype: 'application/pdf',
      buffer: pdfBuffer,
      size: pdfBuffer.length,
      destination: '',
      filename: filename,
      path: '',
      stream: null as any,
    };

    const { path: storagePath, error } = await uploadFile(bucket, path, file);

    if (error) {
      return next(new AppError(`PDF upload failed: ${error.message}`, 400));
    }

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
          filePath: storagePath,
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

    const bucket = process.env.SUPABASE_BUCKET_SLIPS || 'salary-slips';
    const slipsWithUrls = await Promise.all(
      slips.map(async (slip) => {
        if (slip.filePath) {
          const { url } = await getSignedUrl(bucket, slip.filePath, 3600);
          return { ...slip, signedUrl: url };
        }
        return slip;
      }),
    );

    res.json(slipsWithUrls);
  } catch (error) {
    next(error);
  }
};

async function generatePdf(
  user: any,
  salaryStructure: any,
  month: number,
  year: number,
  amounts: { 
    basic: number; 
    totalAllowances: number; 
    deductions: number; 
    netPay: number;
    allowanceDetails: Array<{ name: string; amount: number; isPercentage: boolean }>;
  },
): Promise<Buffer> {
  try {
    const browser = await puppeteer.launch({
      headless: true,
      args: ['--no-sandbox', '--disable-setuid-sandbox'],
    });
    const page = await browser.newPage();

    const allowancesRows = amounts.allowanceDetails.map(allowance => 
      `<tr>
        <td>${allowance.name}${allowance.isPercentage ? ' (%)' : ''}</td>
        <td>${allowance.amount.toFixed(2)}</td>
      </tr>`
    ).join('');

    const html = `
      <!DOCTYPE html>
      <html>
      <head>
        <style>
          body { font-family: Arial, sans-serif; padding: 20px; }
          h1 { text-align: center; }
          table { width: 100%; border-collapse: collapse; margin-top: 20px; }
          th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
          th { background-color: #f2f2f2; }
          .total { font-weight: bold; }
          .section { margin-top: 20px; }
        </style>
      </head>
      <body>
        <h1>Salary Slip</h1>
        <p><strong>User ID:</strong> ${user.id}</p>
        <p><strong>Name:</strong> ${user.name}</p>
        <p><strong>Designation:</strong> ${user.designation.name}</p>
        <p><strong>Department:</strong> ${user.department.name}</p>
        <p><strong>Month:</strong> ${month}/${year}</p>
        
        <div class="section">
          <h3>Salary Breakdown</h3>
          <table>
            <tr>
              <th>Description</th>
              <th>Amount</th>
            </tr>
            <tr>
              <td>Basic Salary</td>
              <td>${amounts.basic.toFixed(2)}</td>
            </tr>
            ${allowancesRows}
            <tr class="total">
              <td>Total Allowances</td>
              <td>${amounts.totalAllowances.toFixed(2)}</td>
            </tr>
            <tr>
              <td>Deductions</td>
              <td>${amounts.deductions.toFixed(2)}</td>
            </tr>
            <tr class="total">
              <td>Net Pay</td>
              <td>${amounts.netPay.toFixed(2)}</td>
            </tr>
          </table>
        </div>
      </body>
      </html>
    `;

    await page.setContent(html);
    const pdf = await page.pdf({ format: 'A4' });
    await browser.close();

    return Buffer.from(pdf);
  } catch (error) {
    console.warn('Puppeteer PDF generation failed, using stub:', error);
    const allowancesList = amounts.allowanceDetails.map(a => `${a.name}: ${a.amount.toFixed(2)}`).join('\n');
    const stubContent = `Salary Slip\nUser: ${user.name}\nMonth: ${month}/${year}\nBasic: ${amounts.basic.toFixed(2)}\nAllowances:\n${allowancesList}\nTotal Allowances: ${amounts.totalAllowances.toFixed(2)}\nDeductions: ${amounts.deductions.toFixed(2)}\nNet Pay: ${amounts.netPay.toFixed(2)}`;
    return Buffer.from(stubContent);
  }
}
