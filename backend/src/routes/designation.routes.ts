import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as designationController from '../controllers/designation.controller';

export const designationRoutes = Router();

designationRoutes.use(authenticate);

designationRoutes.get(
  '/',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  designationController.getAll,
);

designationRoutes.get(
  '/:id',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  designationController.getOne,
);

designationRoutes.post(
  '/',
  [
    body('id').notEmpty().withMessage('ID is required'),
    body('name').notEmpty().withMessage('Name is required'),
    body('scale').notEmpty().withMessage('Scale is required'),
    body('status').notEmpty().withMessage('Status is required'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  designationController.create,
);

designationRoutes.put(
  '/:id',
  validateRequest,
  authorize('DirectorAccounts'),
  designationController.update,
);

designationRoutes.delete(
  '/:id',
  authorize('DirectorAccounts'),
  designationController.remove,
);

