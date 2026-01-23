import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as gradesController from '../controllers/grades.controller';

export const gradesRoutes = Router();

gradesRoutes.use(authenticate);

gradesRoutes.get(
  '/',
  gradesController.getAll,
);

gradesRoutes.get(
  '/:id',
  gradesController.getOne,
);

gradesRoutes.post(
  '/',
  [
    body('name').notEmpty().withMessage('Grade name is required'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  gradesController.create,
);

gradesRoutes.put(
  '/:id',
  [
    body('name').optional().notEmpty().withMessage('Grade name cannot be empty'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  gradesController.update,
);

gradesRoutes.delete(
  '/:id',
  authorize('DirectorAccounts'),
  gradesController.remove,
);
