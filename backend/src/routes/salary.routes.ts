import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as salaryController from '../controllers/salary.controller';

export const salaryRoutes = Router();

salaryRoutes.use(authenticate);

salaryRoutes.get(
  '/salary-masters',
  authorize('HR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  salaryController.getAllSalaryMasters,
);

salaryRoutes.post(
  '/salary-masters',
  [
    body('grade').notEmpty().withMessage('Grade is required'),
    body('basic').isNumeric().withMessage('Basic must be a number'),
    body('allowances').isNumeric().withMessage('Allowances must be a number'),
    body('deductions').isNumeric().withMessage('Deductions must be a number'),
    body('effectiveAt').isISO8601().withMessage('Valid effectiveAt date is required'),
  ],
  validateRequest,
  authorize('DIRECTOR_ACCOUNTS', 'ADMIN'),
  salaryController.createSalaryMaster,
);

salaryRoutes.put(
  '/salary-masters/:id',
  validateRequest,
  authorize('DIRECTOR_ACCOUNTS', 'ADMIN'),
  salaryController.updateSalaryMaster,
);

salaryRoutes.post(
  '/salaries/:employeeId/generate-slip',
  [
    body('month').isInt({ min: 1, max: 12 }).withMessage('Month must be between 1 and 12'),
    body('year').isInt({ min: 2000 }).withMessage('Year must be valid'),
  ],
  validateRequest,
  authorize('DIRECTOR_ACCOUNTS', 'ADMIN'),
  salaryController.generateSlip,
);

salaryRoutes.get(
  '/salaries/slips/:employeeId',
  authorize('USER', 'HR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  salaryController.getSlips,
);

