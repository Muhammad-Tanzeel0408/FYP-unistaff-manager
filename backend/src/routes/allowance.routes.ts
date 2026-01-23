import { Router } from 'express';
import { body, query } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as allowanceController from '../controllers/allowance.controller';

export const allowanceRoutes = Router();

allowanceRoutes.use(authenticate);

allowanceRoutes.get(
  '/',
  [
    query('salaryStructureId').optional().isInt({ min: 1 }).withMessage('Salary structure ID must be a positive integer'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  allowanceController.getAll,
);

allowanceRoutes.get(
  '/salary-structure/:salaryStructureId',
  authorize('DirectorAccounts'),
  allowanceController.getBySalaryStructure,
);

allowanceRoutes.get(
  '/:id',
  authorize('DirectorAccounts'),
  allowanceController.getOne,
);

allowanceRoutes.post(
  '/',
  [
    body('salaryStructureId').notEmpty().withMessage('Salary structure ID is required'),
    body('name').notEmpty().withMessage('Name is required'),
    body('amount').isNumeric().withMessage('Amount must be a number'),
    body('isPercentage').isBoolean().withMessage('isPercentage must be a boolean'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  allowanceController.create,
);

allowanceRoutes.put(
  '/:id',
  authorize('DirectorAccounts'),
  allowanceController.update,
);

allowanceRoutes.delete(
  '/:id',
  authorize('DirectorAccounts'),
  allowanceController.remove,
);