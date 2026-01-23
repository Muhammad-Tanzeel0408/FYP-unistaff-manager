import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as leaveTypeController from '../controllers/leaveType.controller';

export const leaveTypeRoutes = Router();

leaveTypeRoutes.use(authenticate);

leaveTypeRoutes.get(
  '/',
  authorize('DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar'),
  leaveTypeController.getAll,
);

leaveTypeRoutes.get(
  '/:id',
  authorize('DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar'),
  leaveTypeController.getOne,
);

leaveTypeRoutes.post(
  '/',
  [
    body('name').notEmpty().withMessage('Name is required'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  leaveTypeController.create,
);

leaveTypeRoutes.put(
  '/:id',
  [
    body('name').notEmpty().withMessage('Name is required'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  leaveTypeController.update,
);

leaveTypeRoutes.delete(
  '/:id',
  authorize('DirectorAccounts'),
  leaveTypeController.remove,
);