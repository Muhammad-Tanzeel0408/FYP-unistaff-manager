import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as departmentController from '../controllers/department.controller';

export const departmentRoutes = Router();

departmentRoutes.use(authenticate);

departmentRoutes.get(
  '/',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  departmentController.getAll,
);

departmentRoutes.get(
  '/:id',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  departmentController.getOne,
);

departmentRoutes.post(
  '/',
  [body('name').notEmpty().withMessage('Name is required')],
  validateRequest,
  authorize('DirectorAccounts'),
  departmentController.create,
);

departmentRoutes.put(
  '/:id',
  validateRequest,
  authorize('DirectorAccounts'),
  departmentController.update,
);

departmentRoutes.delete(
  '/:id',
  authorize('DirectorAccounts'),
  departmentController.remove,
);

