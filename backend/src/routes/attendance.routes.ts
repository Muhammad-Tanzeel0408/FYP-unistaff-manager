import { Router } from 'express';
import { authenticate, authorize } from '../middleware/auth.middleware';
import * as attendanceController from '../controllers/attendance.controller';

export const attendanceRoutes = Router();

attendanceRoutes.use(authenticate);

attendanceRoutes.get(
  '/:userId',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  attendanceController.getAttendance,
);

