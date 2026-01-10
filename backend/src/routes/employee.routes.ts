import { Router } from 'express';
import { body, query } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as employeeController from '../controllers/employee.controller';

export const employeeRoutes = Router();

employeeRoutes.use(authenticate);

employeeRoutes.get(
  '/',
  [
    query('limit').optional().isInt({ min: 1 }).withMessage('Limit must be a positive integer'),
    query('offset').optional().isInt({ min: 0 }).withMessage('Offset must be a non-negative integer'),
  ],
  validateRequest,
  authorize('USER', 'HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  employeeController.getAll,
);

employeeRoutes.get(
  '/:employeeId',
  authorize('USER', 'HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  employeeController.getOne,
);

employeeRoutes.post(
  '/',
  [
    body('employeeId').notEmpty().withMessage('Employee ID is required'),
    body('name').notEmpty().withMessage('Name is required'),
    body('designationId').notEmpty().withMessage('Designation ID is required'),
    body('departmentId').notEmpty().withMessage('Department ID is required'),
    body('role').notEmpty().withMessage('Role is required'),
  ],
  validateRequest,
  authorize('HR', 'ADMIN'),
  employeeController.create,
);

employeeRoutes.put(
  '/:employeeId',
  validateRequest,
  authorize('HR', 'ADMIN'),
  employeeController.update,
);

employeeRoutes.delete(
  '/:employeeId',
  authorize('ADMIN'),
  employeeController.remove,
);

