import { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { AppError } from '../middleware/errorHandler';
import { getSupabaseClient, getSupabaseAuthClient } from '../utils/supabase.util';

const prisma = new PrismaClient();

export const login = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { email, password } = req.body;

    const supabase = getSupabaseClient();

    // Sign in with Supabase Auth
    const { data: authData, error: authError } = await supabase.auth.signInWithPassword({
      email,
      password,
    });

    if (authError || !authData.user) {
      return next(new AppError('Invalid credentials', 401));
    }

    // Get user from our database
    const user = await prisma.user.findUnique({
      where: { email },
      include: {
        department: true,
        designation: true,
      },
    });

    if (!user || user.status !== 'Active') {
      return next(new AppError('User not found or inactive', 401));
    }

    // Update supabaseUserId if not set
    if (!user.supabaseUserId) {
      await prisma.user.update({
        where: { id: user.id },
        data: { supabaseUserId: authData.user.id },
      });
    }

    res.json({
      accessToken: authData.session?.access_token,
      refreshToken: authData.session?.refresh_token,
      expiresIn: authData.session?.expires_in,
      user: {
        id: user.id,
        email: user.email,
        role: user.role,
        name: user.name,
        department: user.department,
        designation: user.designation,
      },
    });
  } catch (error) {
    next(error);
  }
};

export const refresh = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { refreshToken } = req.body;

    if (!refreshToken) {
      return next(new AppError('Refresh token is required', 400));
    }

    const supabase = getSupabaseClient();

    // Refresh session with Supabase
    const { data, error } = await supabase.auth.refreshSession({
      refresh_token: refreshToken,
    });

    if (error || !data.session) {
      return next(new AppError('Invalid or expired refresh token', 401));
    }

    res.json({
      accessToken: data.session.access_token,
      refreshToken: data.session.refresh_token,
      expiresIn: data.session.expires_in,
    });
  } catch (error) {
    next(error);
  }
};

export const logout = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { refreshToken } = req.body;

    if (refreshToken) {
      const supabase = getSupabaseClient();
      await supabase.auth.signOut();
    }

    res.json({ message: 'Logged out successfully' });
  } catch (error) {
    next(error);
  }
};

export const forgotPassword = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { email } = req.body;

    const user = await prisma.user.findUnique({
      where: { email },
    });

    if (!user) {
      // Don't reveal if user exists
      return res.json({ message: 'If the email exists, a password reset link has been sent' });
    }

    const supabase = getSupabaseClient();

    // Send password reset email via Supabase
    const { error } = await supabase.auth.resetPasswordForEmail(email, {
      redirectTo: `${process.env.APP_BASE_URL || 'http://localhost:3000'}/reset-password`,
    });

    if (error) {
      console.error('Password reset error:', error);
      // Don't reveal the error to prevent email enumeration
    }

    res.json({ message: 'If the email exists, a password reset link has been sent' });
  } catch (error) {
    next(error);
  }
};

export const verifyOtp = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { email, otp } = req.body;

    // For OTP verification, we'll use our existing OTP system
    // but return a Supabase-compatible response
    const otpCode = await prisma.otpCode.findFirst({
      where: {
        email,
        otp,
        used: false,
        expiresAt: { gt: new Date() },
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!otpCode) {
      return next(new AppError('Invalid or expired OTP', 400));
    }

    await prisma.otpCode.update({
      where: { id: otpCode.id },
      data: { used: true },
    });

    // Generate a temporary token for password reset
    // In Supabase, we use the password reset flow instead
    res.json({ 
      message: 'OTP verified successfully. Please use the forgot password flow to reset your password.',
      email 
    });
  } catch (error) {
    next(error);
  }
};

export const resetPassword = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { accessToken, newPassword } = req.body;

    if (!accessToken || !newPassword) {
      return next(new AppError('Access token and new password are required', 400));
    }

    const supabase = getSupabaseAuthClient(accessToken);

    // Update password using Supabase Auth
    const { data, error } = await supabase.auth.updateUser({
      password: newPassword,
    });

    if (error || !data.user) {
      return next(new AppError('Failed to reset password. Token may be invalid or expired.', 400));
    }

    // Update isFirstLogin flag in our database
    const user = await prisma.user.findUnique({
      where: { email: data.user.email! },
    });

    if (user) {
      await prisma.user.update({
        where: { id: user.id },
        data: { isFirstLogin: false },
      });
    }

    res.json({ message: 'Password reset successfully' });
  } catch (error) {
    next(error);
  }
};
