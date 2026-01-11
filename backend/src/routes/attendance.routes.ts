import { Router } from 'express';
import { authenticate, authorize } from '../middleware/auth.middleware';
import * as attendanceController from '../controllers/attendance.controller';

export const attendanceRoutes = Router();

attendanceRoutes.use(authenticate);

attendanceRoutes.get(
  '/:userId',
  authorize('USER', 'HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  attendanceController.getAttendance,
);

