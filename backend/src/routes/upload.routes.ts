import { Router } from 'express';
import multer from 'multer';
import { authenticate } from '../middleware/auth.middleware';
import * as uploadController from '../controllers/upload.controller';

export const uploadRoutes = Router();
const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 5 * 1024 * 1024, // 5MB
  },
  fileFilter: (req, file, cb) => {
    const allowedMimeTypes = ['image/jpeg', 'image/png', 'image/jpg', 'image/webp'];
    if (allowedMimeTypes.includes(file.mimetype)) {
      cb(null, true);
    } else {
      cb(new Error('Invalid file type. Only images are allowed.'));
    }
  },
});

uploadRoutes.use(authenticate);

uploadRoutes.post(
  '/profile-image',
  upload.single('file'),
  uploadController.uploadProfileImage,
);

// Test endpoint for debugging storage issues
uploadRoutes.get(
  '/test-storage',
  uploadController.testStorageConnection,
);

