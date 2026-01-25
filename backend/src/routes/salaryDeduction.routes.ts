import { Router } from 'express';
import { body, param } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as salaryDeductionController from '../controllers/salaryDeduction.controller';

export const salaryDeductionRoutes = Router();

salaryDeductionRoutes.use(authenticate);

salaryDeductionRoutes.get(
  '/',
  salaryDeductionController.getAll,
);

// Get deductions by user ID
salaryDeductionRoutes.get(
  '/user/:userId',
  [
    param('userId').isInt({ min: 1 }).withMessage('User ID must be a positive integer'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  salaryDeductionController.getByUserId,
);

// Set deductions for a user
salaryDeductionRoutes.post(
  '/user/:userId',
  [
    param('userId').isInt({ min: 1 }).withMessage('User ID must be a positive integer'),
    body('deductions').isArray().withMessage('Deductions must be an array'),
    body('deductions.*.type').isIn(['Tax', 'ProvidentFund', 'Other']).withMessage('Deduction type must be Tax, ProvidentFund, or Other'),
    body('deductions.*.name').notEmpty().withMessage('Deduction name is required'),
    body('deductions.*.amount').isNumeric().withMessage('Deduction amount must be a number'),
    body('deductions.*.isPercentage').optional().isBoolean().withMessage('isPercentage must be a boolean'),
    body('basic').optional().isNumeric().withMessage('Basic must be a number'),
    body('gradeId').optional().isInt({ min: 1 }).withMessage('Grade ID must be a positive integer'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  salaryDeductionController.setByUserId,
);

salaryDeductionRoutes.get(
  '/:id',
  salaryDeductionController.getOne,
);

salaryDeductionRoutes.post(
  '/',
  [
    body('salaryStructureId').notEmpty().withMessage('Salary structure ID is required'),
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
