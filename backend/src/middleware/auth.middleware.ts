import { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { AppError } from './errorHandler';
import { getSupabaseClient } from '../utils/supabase.util';

const prisma = new PrismaClient();

export interface AuthRequest extends Request {
  user?: {
    id: number;
    email: string;
    role: string;
    departmentId: number;
  };
}

export const authenticate = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new AppError('No token provided', 401);
    }

    const token = authHeader.substring(7);
    const supabase = getSupabaseClient();

    // Verify token with Supabase
    const { data: { user: supabaseUser }, error } = await supabase.auth.getUser(token);

    if (error || !supabaseUser) {
      throw new AppError('Invalid or expired token', 401);
    }

    // Get user from our database
    const user = await prisma.user.findFirst({
      where: {
        OR: [
          { email: supabaseUser.email! },
          { supabaseUserId: supabaseUser.id },
        ],
      },
    });

    if (!user || user.status !== 'Active') {
      throw new AppError('User not found or inactive', 401);
    }

    // Update supabaseUserId if not set
    if (!user.supabaseUserId) {
      await prisma.user.update({
        where: { id: user.id },
        data: { supabaseUserId: supabaseUser.id },
      });
    }

    req.user = {
      id: user.id,
      email: user.email,
      role: user.role,
      departmentId: user.departmentId,
    };

    next();
  } catch (error) {
    if (error instanceof AppError) {
      return next(error);
    }
    next(new AppError('Authentication failed', 401));
  }
};

export const authorize = (...roles: string[]) => {
  return (req: AuthRequest, res: Response, next: NextFunction) => {
    if (!req.user) {
      return next(new AppError('Authentication required', 401));
    }

    if (!roles.includes(req.user.role)) {
      return next(new AppError('Insufficient permissions', 403));
    }

    next();
  };
};
