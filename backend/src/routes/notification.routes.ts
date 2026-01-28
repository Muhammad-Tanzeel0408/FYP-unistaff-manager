import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as notificationController from '../controllers/notification.controller';

export const notificationRoutes = Router();

notificationRoutes.use(authenticate);

notificationRoutes.get(
  '/',
  notificationController.getAll,
);

notificationRoutes.get(
  '/unread-count',
  notificationController.getUnreadCount,
);

notificationRoutes.post(
  '/mark-read',
  [body('ids').isArray().withMessage('ids must be an array')],
  validateRequest,
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  notificationController.markAsRead,
);

notificationRoutes.post(
  '/send',
  [
    body('title').notEmpty().withMessage('Title is required'),
    body('body').notEmpty().withMessage('Body is required'),
  ],
  validateRequest,
  authorize('HR'),
  notificationController.send,
);

