import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as salaryDeductionController from '../controllers/salaryDeduction.controller';

export const salaryDeductionRoutes = Router();

salaryDeductionRoutes.use(authenticate);

salaryDeductionRoutes.get(
  '/',
  salaryDeductionController.getAll,
);

salaryDeductionRoutes.get(
  '/:id',
  salaryDeductionController.getOne,
);

salaryDeductionRoutes.post(
  '/',
  [
    body('type').isIn(['Tax', 'ProvidentFund', 'Other']).withMessage('Type must be Tax, ProvidentFund, or Other'),
    body('name').notEmpty().withMessage('Name is required'),
    body('amount').isNumeric().withMessage('Amount must be a number'),
    body('isPercentage').optional().isBoolean().withMessage('isPercentage must be a boolean'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  salaryDeductionController.create,
);

salaryDeductionRoutes.put(
  '/:id',
  [
    body('type').optional().isIn(['Tax', 'ProvidentFund', 'Other']).withMessage('Type must be Tax, ProvidentFund, or Other'),
    body('name').optional().notEmpty().withMessage('Name cannot be empty'),
    body('amount').optional().isNumeric().withMessage('Amount must be a number'),
    body('isPercentage').optional().isBoolean().withMessage('isPercentage must be a boolean'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  salaryDeductionController.update,
);

salaryDeductionRoutes.delete(
  '/:id',
  authorize('DirectorAccounts'),
  salaryDeductionController.remove,
);
