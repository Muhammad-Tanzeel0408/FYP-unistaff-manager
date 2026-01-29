import { AuthRequest } from '../middleware/auth.middleware';
import { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { AppError } from '../middleware/errorHandler';
import { getSupabaseClient } from '../utils/supabase.util';
import { sendOtpEmail } from '../utils/email.util';
import * as crypto from 'crypto';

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
      return res.json({ message: 'Failed with code 45874' });
    }

    // Generate 6-digit OTP
    const otp = crypto.randomInt(100000, 999999).toString();
    
    // Store OTP in database with 10 minute expiration
    const expiresAt = new Date();
    expiresAt.setMinutes(expiresAt.getMinutes() + 10);

    await prisma.otpCode.create({
      data: {
        email,
        otp,
        expiresAt,
        used: false,
      },
    });

    // Send OTP via email
    try {
      await sendOtpEmail(email, otp);
    } catch (error) {
      console.error('Failed to send OTP email:', error);
      // Don't reveal the error to prevent email enumeration
    }

    res.json({ message: 'An otp has been sent to the provided email' });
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

    // Find valid OTP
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

    // Mark OTP as used
    await prisma.otpCode.update({
      where: { id: otpCode.id },
      data: { used: true },
    });

    // Generate a temporary reset token (valid for 15 minutes)
    const resetToken = crypto.randomBytes(32).toString('hex');
    const resetTokenExpiry = new Date();
    resetTokenExpiry.setMinutes(resetTokenExpiry.getMinutes() + 15);

    // Store reset token in OTP table (reusing the same record)
    await prisma.otpCode.update({
      where: { id: otpCode.id },
      data: {
        otp: resetToken, // Store reset token in otp field
        expiresAt: resetTokenExpiry,
        used: false, // Allow it to be used once for password reset
      },
    });

    res.json({ 
      message: 'OTP verified successfully',
      resetToken,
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
    const { resetToken, newPassword } = req.body;

    if (!resetToken || !newPassword) {
      return next(new AppError('Reset token and new password are required', 400));
    }

    if (newPassword.length < 6) {
      return next(new AppError('Password must be at least 6 characters', 400));
    }

    // Verify reset token (no need for email since resetToken should be unique)
    const tokenRecord = await prisma.otpCode.findFirst({
      where: {
        otp: resetToken, // Reset token is stored in otp field
        used: false,
        expiresAt: { gt: new Date() },
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!tokenRecord) {
      return next(new AppError('Invalid or expired reset token', 401));
    }

    // Mark token as used
    await prisma.otpCode.update({
      where: { id: tokenRecord.id },
      data: { used: true },
    });

    // Get user from database using the email from token record
    const user = await prisma.user.findUnique({
      where: { email: tokenRecord.email },
    });

    if (!user || !user.supabaseUserId) {
      return next(new AppError('User not found', 404));
    }

    // Update password in Supabase using admin API
    const supabase = getSupabaseClient();
    
    const { data, error } = await supabase.auth.admin.updateUserById(
      user.supabaseUserId,
      { password: newPassword }
    );

    if (error) {
      console.error('Supabase password update error:', error);
      return next(new AppError('Failed to reset password', 500));
    }

    // Update isFirstLogin flag in our database
    await prisma.user.update({
      where: { id: user.id },
      data: { isFirstLogin: false },
    });

    res.json({ message: 'Password reset successfully' });
  } catch (error) {
    next(error);
  }
};

export const changePassword = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { oldPass, newPass, confPass } = req.body;
    if (!oldPass || !newPass || !confPass) {
      return next(new AppError('All fields are required', 400));
    }
    if (newPass !== confPass) {
      return next(new AppError('New password and confirm password do not match', 400));
    }
    if (newPass.length < 6) {
      return next(new AppError('New password must be at least 6 characters', 400));
    }
    if (!req.user) {
      return next(new AppError('Unauthorized', 401));
    }
    const user = await prisma.user.findUnique({ where: { id: req.user.id } });
    if (!user || !user.email || !user.supabaseUserId) {
      return next(new AppError('User not found', 404));
    }
    const supabase = getSupabaseClient();
    // Verify old password by trying to sign in
    const { data: authData, error: authError } = await supabase.auth.signInWithPassword({
      email: user.email,
      password: oldPass,
    });
    if (authError || !authData.user) {
      return next(new AppError('Old password is incorrect', 400));
    }
    // Update password in Supabase
    const { error: updateError } = await supabase.auth.admin.updateUserById(
      user.supabaseUserId,
      { password: newPass }
    );
    if (updateError) {
      return next(new AppError('Failed to update password', 500));
    }
    res.json({ message: 'Password changed successfully' });
  } catch (error) {
    next(error);
  }
};