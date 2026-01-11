import { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { AppError } from '../middleware/errorHandler';
import { uploadFile, getSignedUrl } from '../utils/supabase.util';

const prisma = new PrismaClient();

export const uploadProfileImage = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const file = req.file;
    const { userId } = req.body;

    if (!file) {
      return next(new AppError('No file provided', 400));
    }

    if (!userId) {
      return next(new AppError('userId is required', 400));
    }

    const userIdInt = parseInt(userId);

    const bucket = process.env.SUPABASE_BUCKET_PROFILES || 'profiles';
    const extension = file.originalname.split('.').pop();
    const filename = `${Date.now()}.${extension}`;
    const path = `profiles/${userIdInt}/${filename}`;

    const { path: storagePath, error } = await uploadFile(bucket, path, file);

    if (error) {
      return next(new AppError(`Upload failed: ${error.message}`, 400));
    }

    await prisma.user.update({
      where: { id: userIdInt },
      data: { profileImagePath: storagePath },
    });

    const { url, error: urlError } = await getSignedUrl(bucket, storagePath, 3600);

    if (urlError) {
      return next(new AppError(`Failed to generate signed URL: ${urlError.message}`, 400));
    }

    res.json({
      path: storagePath,
      signedUrl: url,
    });
  } catch (error) {
    next(error);
  }
};
