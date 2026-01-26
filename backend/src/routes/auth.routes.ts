import { authenticate } from '../middleware/auth.middleware';
import { Router } from 'express';
import { body } from 'express-validator';
import { validateRequest } from '../middleware/validateRequest';
import * as authController from '../controllers/auth.controller';

export const authRoutes = Router();

authRoutes.post(
  '/login',
  [
    body('email').isEmail().withMessage('Valid email is required'),
    body('password').notEmpty().withMessage('Password is required'),
  ],
  validateRequest,
  authController.login,
);

authRoutes.post(
  '/refresh',
  [body('refreshToken').notEmpty().withMessage('refreshToken is required')],
  validateRequest,
  authController.refresh,
);

authRoutes.post(
  '/logout',
  [body('refreshToken').notEmpty().withMessage('refreshToken is required')],
  validateRequest,
  authController.logout,
);

authRoutes.post(
  '/forgot',
  [body('email').isEmail().withMessage('Valid email is required')],
  validateRequest,
  authController.forgotPassword,
);

authRoutes.post(
  '/verify-otp',
  [
    body('email').isEmail().withMessage('Valid email is required'),
    body('otp').isLength({ min: 6, max: 6 }).withMessage('OTP must be 6 digits'),
  ],
  validateRequest,
  authController.verifyOtp,
);

authRoutes.post(
  '/reset',
  [
    body('resetToken').notEmpty().withMessage('Reset token is required'),
    body('email').isEmail().withMessage('Valid email is required'),
    body('newPassword')
      .isLength({ min: 6 })
      .withMessage('newPassword must be at least 6 characters'),
  ],
  validateRequest,
  authController.resetPassword,
);

authRoutes.post(
  '/change-password',
  authenticate,
  [
    body('oldPass').notEmpty().withMessage('Old password is required'),
    body('newPass').isLength({ min: 6 }).withMessage('New password must be at least 6 characters'),
    body('confPass').notEmpty().withMessage('Confirm password is required'),
  ],
  validateRequest,
  authController.changePassword,
);
