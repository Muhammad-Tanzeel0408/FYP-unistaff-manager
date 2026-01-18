import { Request, Response, NextFunction } from 'express';
import axios from 'axios';
import { PrismaClient } from '@prisma/client';
import { Role } from '@prisma/client';
import { AppError } from '../middleware/errorHandler';

const prisma = new PrismaClient();

export const getAttendance = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { userId } = req.params;
    const { from, to } = req.query;

    const user = await prisma.user.findUnique({
      where: { id: parseInt(userId.toString()) },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    const attendanceServerUrl = process.env.ATTENDANCE_SERVER_URL;

    if (attendanceServerUrl) {
      try {
        const response = await axios.get(`${attendanceServerUrl}/attendance/${userId}`, {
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
      userId,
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
