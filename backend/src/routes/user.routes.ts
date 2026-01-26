import { Router } from 'express';
import { body, query } from 'express-validator';
import multer from 'multer';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { validateRequest } from '../middleware/validateRequest';
import * as userController from '../controllers/user.controller';

export const userRoutes = Router();

const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 5 * 1024 * 1024, // 5MB
  },
  fileFilter: (req, file, cb) => {
    const allowedMimeTypes = [
      'image/jpeg',
      'image/png',
      'image/jpg',
      'image/webp',
      'image/gif',
      'image/bmp',
      'image/svg+xml',
      'image/avif',
    ];
    if (allowedMimeTypes.includes(file.mimetype)) {
      cb(null, true);
    } else {
      cb(new Error(`Invalid file type: ${file.mimetype}. Only images are allowed.`));
    }
  },
});

userRoutes.use(authenticate);

// Self-service routes (must come before /:id)
userRoutes.get(
  '/me',
  userController.getMe
);

userRoutes.put(
  '/me',
  upload.single('profileImage'),
  [
    body('email').optional().isEmail().withMessage('Valid email is required'),
    body('name').optional().notEmpty().withMessage('Name cannot be empty'),
    body('mobileNumber').optional().notEmpty().withMessage('Mobile number cannot be empty'),
  ],
  validateRequest,
  userController.update,
);

// Admin operations: List all users
userRoutes.get(
  '/',
  [
    query('limit').optional().isInt({ min: 1 }).withMessage('Limit must be a positive integer'),
    query('offset').optional().isInt({ min: 0 }).withMessage('Offset must be a non-negative integer'),
  ],
  validateRequest,
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  userController.getAll,
);

// Admin operations: Get user by ID
userRoutes.get(
  '/:id',
  authorize('Teacher', 'DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar', 'HR'),
  userController.getOne,
);

// Admin operations: Create user
userRoutes.post(
  '/',
  upload.single('profileImage'),
  [
    body('name').notEmpty().withMessage('Name is required'),
    body('designationId').notEmpty().withMessage('Designation ID is required'),
    body('departmentId').notEmpty().withMessage('Department ID is required'),
    body('role').notEmpty().withMessage('Role is required'),
    body('email').isEmail().withMessage('Valid email is required'),
    body('password').isLength({ min: 6 }).withMessage('Password must be at least 6 characters'),
  ],
  validateRequest,
  authorize('DirectorAccounts'),
  userController.create,
);

// Admin operations: Update user
userRoutes.put(
  '/:id',
  upload.single('profileImage'),
  validateRequest,
  authorize('DirectorAccounts'),
  userController.update,
);

// Admin operations: Delete user
userRoutes.delete(
  '/:id',
  authorize('DirectorAccounts'),
  userController.remove,
);
