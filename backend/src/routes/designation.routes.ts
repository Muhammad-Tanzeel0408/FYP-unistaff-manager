import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as designationController from '../controllers/designation.controller';

export const designationRoutes = Router();

designationRoutes.use(authenticate);

designationRoutes.get(
  '/',
  authorize('USER', 'HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  designationController.getAll,
);

designationRoutes.get(
  '/:id',
  authorize('USER', 'HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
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
  authorize('HR', 'ADMIN'),
  designationController.create,
);

designationRoutes.put(
  '/:id',
  validateRequest,
  authorize('HR', 'ADMIN'),
  designationController.update,
);

designationRoutes.delete(
  '/:id',
  authorize('ADMIN'),
  designationController.remove,
);

