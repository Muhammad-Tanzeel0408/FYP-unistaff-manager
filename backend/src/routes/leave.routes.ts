import { Router } from 'express';
import { body, query } from 'express-validator';
import multer from 'multer';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as leaveController from '../controllers/leave.controller';

export const leaveRoutes = Router();
const upload = multer({ storage: multer.memoryStorage() });

leaveRoutes.use(authenticate);

leaveRoutes.post(
  '/',
  upload.single('file'),
  [
    body('userId').notEmpty().withMessage('User ID is required'),
    body('leaveType').notEmpty().isString().withMessage('Leave type name is required'),
    body('fromDate').isISO8601().withMessage('Valid fromDate is required'),
    body('toDate').isISO8601().withMessage('Valid toDate is required'),
    body('reason').notEmpty().withMessage('Reason is required'),
    body('isHalfDay').optional().isBoolean().withMessage('isHalfDay must be a boolean'),
  ],
  validateRequest,
  authorize('Teacher', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  leaveController.create,
);

leaveRoutes.get(
  '/',
  [
    query('limit').optional().isInt({ min: 1 }),
    query('offset').optional().isInt({ min: 0 }),
  ],
  validateRequest,
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  leaveController.getAll,
);

// Specific routes must come BEFORE parameterized routes
leaveRoutes.get(
  '/types',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  leaveController.getLeaveTypes,
);

leaveRoutes.get(
  '/policies',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  leaveController.getLeavePolicies,
);

leaveRoutes.get(
  '/getLeaveStats',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  leaveController.getLeaveStats,
);

leaveRoutes.get(
  '/getLeaveBalance',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  leaveController.getLeaveBalance,
);

leaveRoutes.get(
  '/today-status',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  leaveController.getTodayEmployeeStatus,
);

// Debug endpoint to check raw leave data
leaveRoutes.get(
  '/debug-data',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  leaveController.debugLeaveData,
);

// Parameterized routes must come AFTER specific routes
leaveRoutes.get(
  '/:id',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  leaveController.getOne,
);

leaveRoutes.put(
  '/:id/approve',
  authorize('DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar'),
  leaveController.approve,
);

leaveRoutes.put(
  '/:id/reject',
  [body('reviewComments').notEmpty().withMessage('Review comments are required for rejection')],
  validateRequest,
  authorize('DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar'),
  leaveController.reject,
);


