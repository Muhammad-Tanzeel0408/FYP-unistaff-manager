import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as departmentController from '../controllers/department.controller';

export const departmentRoutes = Router();

departmentRoutes.use(authenticate);

departmentRoutes.get(
  '/',
  authorize('USER', 'HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  departmentController.getAll,
);

departmentRoutes.get(
  '/:id',
  authorize('USER', 'HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  departmentController.getOne,
);

departmentRoutes.post(
  '/',
  [body('name').notEmpty().withMessage('Name is required')],
  validateRequest,
  authorize('HR', 'ADMIN'),
  departmentController.create,
);

departmentRoutes.put(
  '/:id',
  validateRequest,
  authorize('HR', 'ADMIN'),
  departmentController.update,
);

departmentRoutes.delete(
  '/:id',
  authorize('ADMIN'),
  departmentController.remove,
);

