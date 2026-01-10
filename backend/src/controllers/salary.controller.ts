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
    const salaryMasters = await prisma.salaryMaster.findMany({
      where: { isActive: true },
      orderBy: { effectiveAt: 'desc' },
    });
    res.json(salaryMasters);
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

    const salaryMaster = await prisma.salaryMaster.create({
      data: {
        grade,
        basic: parseFloat(basic),
        allowances: parseFloat(allowances),
        deductions: parseFloat(deductions),
        effectiveAt: new Date(effectiveAt),
        isActive: isActive ?? true,
      },
    });

    res.status(201).json(salaryMaster);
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

    const salaryMaster = await prisma.salaryMaster.findUnique({
      where: { id: parseInt(idStr) },
    });

    if (!salaryMaster) {
      return next(new AppError(`Salary master with ID ${idStr} not found`, 404));
    }

    const data: any = {};
    if (updateData.grade) data.grade = updateData.grade;
    if (updateData.basic !== undefined) data.basic = parseFloat(updateData.basic);
    if (updateData.allowances !== undefined) data.allowances = parseFloat(updateData.allowances);
    if (updateData.deductions !== undefined) data.deductions = parseFloat(updateData.deductions);
    if (updateData.effectiveAt) data.effectiveAt = new Date(updateData.effectiveAt);
    if (updateData.isActive !== undefined) data.isActive = updateData.isActive;

    const updated = await prisma.salaryMaster.update({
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
    const { employeeId } = req.params;
    const employeeIdStr = Array.isArray(employeeId) ? employeeId[0] : employeeId;
    const employeeIdInt = parseInt(employeeIdStr);
    const { month, year } = req.body;

    const employee = await prisma.employee.findUnique({
      where: { id: employeeIdInt },
      include: {
        designation: true,
        department: true,
      },
    });

    if (!employee) {
      return next(new AppError('Employee not found', 404));
    }

    const existing = await prisma.salarySlip.findFirst({
      where: {
        employeeId: employeeIdInt,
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

    const salaryMaster = await prisma.salaryMaster.findFirst({
      where: {
        grade: employee.designation.scale,
        isActive: true,
      },
      orderBy: { effectiveAt: 'desc' },
    });

    if (!salaryMaster) {
      return next(
        new AppError(
          `No active salary master found for grade ${employee.designation.scale}`,
          404,
        ),
      );
    }

    const basic = salaryMaster.basic.toNumber();
    const allowances = salaryMaster.allowances.toNumber();
    const deductions = salaryMaster.deductions.toNumber();
    const netPay = basic + allowances - deductions;

    // Generate PDF
    const pdfBuffer = await generatePdf(employee, salaryMaster, month, year, {
      basic: basic,
      allowances: allowances,
      deductions: deductions,
      netPay: netPay,
    });

    // Upload to Supabase
    const bucket = process.env.SUPABASE_BUCKET_SLIPS || 'salary-slips';
    const filename = `${year}-${String(month).padStart(2, '0')}.pdf`;
    const path = `salary-slips/${employeeId}/${filename}`;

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
        employeeId: employeeIdInt,
        salaryMasterId: salaryMaster.id,
        month: parseInt(month),
        year: parseInt(year),
        basic,
        allowances,
        deductions,
        netPay,
        filePath: storagePath,
      },
      include: {
        employee: {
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
    const { employeeId } = req.params;
    const employeeIdStr = Array.isArray(employeeId) ? employeeId[0] : employeeId;
    const employeeIdInt = parseInt(employeeIdStr);

    const employee = await prisma.employee.findUnique({
      where: { id: employeeIdInt },
    });

    if (!employee) {
      return next(new AppError('Employee not found', 404));
    }

    const slips = await prisma.salarySlip.findMany({
      where: { employeeId: employeeIdInt },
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
  employee: any,
  salaryMaster: any,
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
        <p><strong>Employee ID:</strong> ${employee.id}</p>
        <p><strong>Name:</strong> ${employee.name}</p>
        <p><strong>Designation:</strong> ${employee.designation.name}</p>
        <p><strong>Department:</strong> ${employee.department.name}</p>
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
    const stubContent = `Salary Slip\nEmployee: ${employee.name}\nMonth: ${month}/${year}\nNet Pay: ${amounts.netPay.toFixed(2)}`;
    return Buffer.from(stubContent);
  }
}

