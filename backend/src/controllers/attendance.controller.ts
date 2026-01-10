import { Request, Response, NextFunction } from 'express';
import axios from 'axios';
import { PrismaClient } from '@prisma/client';
import { AppError } from '../middleware/errorHandler';

const prisma = new PrismaClient();

export const getAttendance = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { employeeId } = req.params;
    const { from, to } = req.query;

    const employee = await prisma.employee.findUnique({
      where: { id: parseInt(employeeId.toString()) },
    });

    if (!employee) {
      return next(new AppError('Employee not found', 404));
    }

    const attendanceServerUrl = process.env.ATTENDANCE_SERVER_URL;

    if (attendanceServerUrl) {
      try {
        const response = await axios.get(`${attendanceServerUrl}/attendance/${employeeId}`, {
          params: { from, to },
          timeout: 5000,
        });
        return res.json(response.data);
      } catch (error) {
        console.warn('Attendance server unavailable, returning stub data:', error);
      }
    }

    // Return stub data
    res.json({
      employeeId,
      from: from || new Date().toISOString().split('T')[0],
      to: to || new Date().toISOString().split('T')[0],
      totalDays: 0,
      presentDays: 0,
      absentDays: 0,
      leaveDays: 0,
      records: [],
      note: 'This is stub data. Configure ATTENDANCE_SERVER_URL to connect to the actual attendance system.',
    });
  } catch (error) {
    next(error);
  }
};

