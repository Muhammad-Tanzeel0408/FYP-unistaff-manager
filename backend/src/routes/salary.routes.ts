import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as salaryController from '../controllers/salary.controller';

export const salaryRoutes = Router();

salaryRoutes.use(authenticate);

salaryRoutes.get(
  '/salary-masters',
  authorize('HR'),
  salaryController.getAllSalaryMasters,
);

salaryRoutes.post(
  '/salary-masters',
  [
    body('grade').notEmpty().withMessage('Grade is required'),
    body('basic').isNumeric().withMessage('Basic must be a number'),
    body('deductions').isNumeric().withMessage('Deductions must be a number'),
    body('effectiveAt').isISO8601().withMessage('Valid effectiveAt date is required'),
    body('allowances').optional().isArray().withMessage('Allowances must be an array'),
    body('allowances.*.name').optional().notEmpty().withMessage('Allowance name is required'),
    body('allowances.*.amount').optional().isNumeric().withMessage('Allowance amount must be a number'),
    body('allowances.*.isPercentage').optional().isBoolean().withMessage('isPercentage must be a boolean'),
  ],
  validateRequest,
  authorize('HR'),
  salaryController.createSalaryMaster,
);

salaryRoutes.put(
  '/salary-masters/:id',
  validateRequest,
  authorize('HR'),
  salaryController.updateSalaryMaster,
);

salaryRoutes.post(
  '/salaries/:userId/generate-slip',
  [
    body('month').isInt({ min: 1, max: 12 }).withMessage('Month must be between 1 and 12'),
    body('year').isInt({ min: 2000 }).withMessage('Year must be valid'),
  ],
  validateRequest,
  authorize('HR'),
  salaryController.generateSlip,
);

salaryRoutes.get(
  '/salaries/slips/:userId',
  authorize('Teacher', 'HR', 'HOD', 'IC', 'VC', 'Registrar'),
  salaryController.getSlips,
);

