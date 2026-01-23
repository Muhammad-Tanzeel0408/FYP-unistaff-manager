import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as leavePolicyController from '../controllers/leavePolicy.controller';

export const leavePolicyRoutes = Router();

leavePolicyRoutes.use(authenticate);

leavePolicyRoutes.get(
  '/',
  authorize('DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar'),
  leavePolicyController.getAll,
);

leavePolicyRoutes.get(
  '/:id',
  authorize('DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar'),
  leavePolicyController.getOne,
);

leavePolicyRoutes.post(
  '/',
  [
    body('leaveTypeId').notEmpty().withMessage('Leave type ID is required'),
    body('noOfDays').isInt({ min: 0 }).withMessage('Number of days must be a positive integer'),
    body('eligibility').notEmpty().withMessage('Eligibility is required'),
    body('departmentType').notEmpty().withMessage('Department type is required'),
    body('isForMale').isBoolean().withMessage('isForMale must be a boolean'),
    body('isForFemale').isBoolean().withMessage('isForFemale must be a boolean'),
    body('canBeShortLeave').isBoolean().withMessage('canBeShortLeave must be a boolean'),
    body('canBeFullLeave').isBoolean().withMessage('canBeFullLeave must be a boolean'),
    body('isFullPaid').isBoolean().withMessage('isFullPaid must be a boolean'),
    body('isHalfPaid').isBoolean().withMessage('isHalfPaid must be a boolean'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  leavePolicyController.create,
);

leavePolicyRoutes.put(
  '/:id',
  authorize('DirectorAccounts'),
  leavePolicyController.update,
);

leavePolicyRoutes.delete(
  '/:id',
  authorize('DirectorAccounts'),
  leavePolicyController.remove,
);