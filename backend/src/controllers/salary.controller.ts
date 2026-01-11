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
    const { grade, basic, allowances, deductions, effectiveAt, isActive } = req.body;

    const salaryStructure = await prisma.salaryStructure.create({
      data: {
        grade,
        basic: parseFloat(basic),
        allowances: parseFloat(allowances),
        deductions: parseFloat(deductions),
        effectiveAt: new Date(effectiveAt),
        isActive: isActive ?? true,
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

    const data: any = {};
    if (updateData.grade) data.grade = updateData.grade;
    if (updateData.basic !== undefined) data.basic = parseFloat(updateData.basic);
    if (updateData.allowances !== undefined) data.allowances = parseFloat(updateData.allowances);
    if (updateData.deductions !== undefined) data.deductions = parseFloat(updateData.deductions);
    if (updateData.effectiveAt) data.effectiveAt = new Date(updateData.effectiveAt);
    if (updateData.isActive !== undefined) data.isActive = updateData.isActive;

    const updated = await prisma.salaryStructure.update({
      where: { id: parseInt(idStr) },
      data,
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
    const allowances = salaryStructure.allowances.toNumber();
    const deductions = salaryStructure.deductions.toNumber();
    const netPay = basic + allowances - deductions;

    // Generate PDF
    const pdfBuffer = await generatePdf(user, salaryStructure, month, year, {
      basic: basic,
      allowances: allowances,
      deductions: deductions,
      netPay: netPay,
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

    // Create salary slip record
    const slip = await prisma.salarySlip.create({
      data: {
        userId: userIdInt,
        salaryMasterId: salaryStructure.id,
        month: parseInt(month),
        year: parseInt(year),
        basic,
        allowances,
        deductions,
        netPay,
        filePath: storagePath,
      },
      include: {
        user: {
          select: {
            id: true,
            name: true,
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
  amounts: { basic: number; allowances: number; deductions: number; netPay: number },
): Promise<Buffer> {
  try {
    const browser = await puppeteer.launch({
      headless: true,
      args: ['--no-sandbox', '--disable-setuid-sandbox'],
    });
    const page = await browser.newPage();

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
        </style>
      </head>
      <body>
        <h1>Salary Slip</h1>
        <p><strong>User ID:</strong> ${user.id}</p>
        <p><strong>Name:</strong> ${user.name}</p>
        <p><strong>Designation:</strong> ${user.designation.name}</p>
        <p><strong>Department:</strong> ${user.department.name}</p>
        <p><strong>Month:</strong> ${month}/${year}</p>
        <table>
          <tr>
            <th>Description</th>
            <th>Amount</th>
          </tr>
          <tr>
            <td>Basic Salary</td>
            <td>${amounts.basic.toFixed(2)}</td>
          </tr>
          <tr>
            <td>Allowances</td>
            <td>${amounts.allowances.toFixed(2)}</td>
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
      </body>
      </html>
    `;

    await page.setContent(html);
    const pdf = await page.pdf({ format: 'A4' });
    await browser.close();

    return Buffer.from(pdf);
  } catch (error) {
    console.warn('Puppeteer PDF generation failed, using stub:', error);
    const stubContent = `Salary Slip\nUser: ${user.name}\nMonth: ${month}/${year}\nNet Pay: ${amounts.netPay.toFixed(2)}`;
    return Buffer.from(stubContent);
  }
}
