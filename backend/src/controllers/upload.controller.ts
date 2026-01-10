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
    const { employeeId } = req.body;

    if (!file) {
      return next(new AppError('No file provided', 400));
    }

    if (!employeeId) {
      return next(new AppError('employeeId is required', 400));
    }

    const employeeIdInt = parseInt(employeeId);

    const bucket = process.env.SUPABASE_BUCKET_PROFILES || 'profiles';
    const extension = file.originalname.split('.').pop();
    const filename = `${Date.now()}.${extension}`;
    const path = `profiles/${employeeIdInt}/${filename}`;

    const { path: storagePath, error } = await uploadFile(bucket, path, file);

    if (error) {
      return next(new AppError(`Upload failed: ${error.message}`, 400));
    }

    await prisma.employee.update({
      where: { id: employeeIdInt },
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

