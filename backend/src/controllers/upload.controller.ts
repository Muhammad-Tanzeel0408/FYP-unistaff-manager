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

    const { publicUrl, error } = await uploadFile(bucket, path, file);

    if (error) {
      console.error('Profile image upload failed:', error);
      return next(new AppError(`Upload failed: ${error.message || 'Unknown error'}`, 400));
    }

    await prisma.user.update({
      where: { id: userIdInt },
      data: { profileImagePath: publicUrl },
    });

    res.json({
      url: publicUrl,
    });
  } catch (error) {
    console.error('Unexpected error in uploadProfileImage:', error);
    next(error);
  }
};

// Test endpoint to debug Supabase storage
export const testStorageConnection = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const supabaseUrl = process.env.SUPABASE_URL;
    const supabaseServiceKey = process.env.SUPABASE_SERVICE_KEY;

    if (!supabaseUrl || !supabaseServiceKey) {
      return res.status(500).json({ error: 'Supabase configuration missing' });
    }

    // Test with a simple text file
    const testFile = {
      buffer: Buffer.from('test content'),
      mimetype: 'text/plain',
      originalname: 'test.txt'
    } as Express.Multer.File;

    const bucket = 'profiles';
    const path = `test/test-${Date.now()}.txt`;

    const { publicUrl, error } = await uploadFile(bucket, path, testFile);

    if (error) {
      return res.status(500).json({ 
        error: 'Storage test failed', 
        details: error.message || error,
        supabaseUrl: supabaseUrl.substring(0, 30) + '...',
        hasServiceKey: !!supabaseServiceKey
      });
    }

    res.json({
      success: true,
      message: 'Storage connection working',
      testFileUrl: publicUrl
    });
  } catch (error: any) {
    console.error('Storage test error:', error);
    res.status(500).json({ 
      error: 'Storage test failed', 
      details: error.message || error 
    });
  }
};
