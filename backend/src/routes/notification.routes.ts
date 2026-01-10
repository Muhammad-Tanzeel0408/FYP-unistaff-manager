import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as notificationController from '../controllers/notification.controller';

export const notificationRoutes = Router();

notificationRoutes.use(authenticate);

notificationRoutes.get(
  '/',
  authorize('USER', 'HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  notificationController.getAll,
);

notificationRoutes.post(
  '/mark-read',
  [body('ids').isArray().withMessage('ids must be an array')],
  validateRequest,
  authorize('USER', 'HR', 'HOD', 'IC', 'VC', 'REGISTRAR', 'DIRECTOR_ACCOUNTS', 'ADMIN'),
  notificationController.markAsRead,
);

notificationRoutes.post(
  '/send',
  [
    body('title').notEmpty().withMessage('Title is required'),
    body('body').notEmpty().withMessage('Body is required'),
  ],
  validateRequest,
  authorize('ADMIN'),
  notificationController.send,
);

