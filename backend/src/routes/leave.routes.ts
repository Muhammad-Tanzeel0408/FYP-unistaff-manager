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
    body('employeeId').notEmpty().withMessage('Employee ID is required'),
    body('type').notEmpty().withMessage('Type is required'),
    body('fromDate').isISO8601().withMessage('Valid fromDate is required'),
    body('toDate').isISO8601().withMessage('Valid toDate is required'),
    body('reason').notEmpty().withMessage('Reason is required'),
  ],
  validateRequest,
  authorize('USER', 'HR', 'ADMIN'),
  leaveController.create,
);

leaveRoutes.get(
  '/',
  [
    query('limit').optional().isInt({ min: 1 }),
    query('offset').optional().isInt({ min: 0 }),
  ],
  validateRequest,
  authorize('USER', 'HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  leaveController.getAll,
);

leaveRoutes.get(
  '/:id',
  authorize('USER', 'HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  leaveController.getOne,
);

leaveRoutes.put(
  '/:id/approve',
  authorize('HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'ADMIN'),
  leaveController.approve,
);

leaveRoutes.put(
  '/:id/reject',
  [body('reviewComments').notEmpty().withMessage('Review comments are required for rejection')],
  validateRequest,
  authorize('HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'ADMIN'),
  leaveController.reject,
);

