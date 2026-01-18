import { Router } from 'express';
import { authenticate, authorize } from '../middleware/auth.middleware';
import * as attendanceController from '../controllers/attendance.controller';

export const attendanceRoutes = Router();

attendanceRoutes.use(authenticate);

attendanceRoutes.get(
  '/:userId',
  authorize('Teacher', 'HR', 'HOD', 'IC', 'VC', 'Registrar'),
  attendanceController.getAttendance,
);

