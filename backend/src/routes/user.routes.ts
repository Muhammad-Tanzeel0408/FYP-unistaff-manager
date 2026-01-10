import { Router } from 'express';
import { body } from 'express-validator';
import { authenticate } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as userController from '../controllers/user.controller';

export const userRoutes = Router();

userRoutes.use(authenticate);

userRoutes.get(
  '/me',
  validateRequest,
  userController.getMe
);

userRoutes.put(
  '/me',
  [
    body('email').optional().isEmail().withMessage('Valid email is required'),
    body('name').optional().notEmpty().withMessage('Name cannot be empty'),
    body('mobileNumber').optional().notEmpty().withMessage('Mobile number cannot be empty'),
  ],
  validateRequest,
  userController.updateProfile,
);

