import { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcrypt';
import jwt from 'jsonwebtoken';
import { AppError } from '../middleware/errorHandler';
import { generateAccessToken, generateRefreshToken } from '../utils/jwt.util';
import { sendOtpEmail } from '../utils/email.util';

const prisma = new PrismaClient();
const refreshTokens = new Map<string, { userId: number; expiresAt: Date }>();

export const login = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { email, password } = req.body;

    const user = await prisma.user.findUnique({
      where: { email },
      include: { employees: true },
    });

    if (!user || user.status !== 'Active') {
      return next(new AppError('Invalid credentials', 401));
    }

    const isPasswordValid = await bcrypt.compare(password, user.password);
    if (!isPasswordValid) {
      return next(new AppError('Invalid credentials', 401));
    }

    const tokens = {
      accessToken: generateAccessToken({ sub: user.id, role: user.role }),
      refreshToken: generateRefreshToken({ sub: user.id, role: user.role }),
    };

    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + 30);
    refreshTokens.set(tokens.refreshToken, { userId: user.id, expiresAt });

    res.json({
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      user: {
        id: user.id,
        email: user.email,
        role: user.role,
        employeeId: user.employees && user.employees.length > 0 ? user.employees[0].id : null,
        employee: user.employees && user.employees.length > 0 ? user.employees[0] : null,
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

    const secret = process.env.JWT_REFRESH_TOKEN_SECRET;
    if (!secret) {
      return next(new AppError('JWT secret not configured', 500));
    }

    const decoded = jwt.verify(refreshToken, secret);
    if (typeof decoded === 'string' || !decoded || typeof decoded !== 'object') {
      return next(new AppError('Invalid refresh token', 401));
    }
    const payload = decoded as jwt.JwtPayload & { sub: number; role: string };
    if (!payload.sub || !payload.role || typeof payload.sub !== 'number') {
      return next(new AppError('Invalid refresh token', 401));
    }

    const storedToken = refreshTokens.get(refreshToken);

    if (!storedToken || storedToken.expiresAt < new Date()) {
      return next(new AppError('Invalid refresh token', 401));
    }

    const user = await prisma.user.findUnique({
      where: { id: payload.sub },
    });

    if (!user || user.status !== 'Active') {
      return next(new AppError('User not found or inactive', 401));
    }

    refreshTokens.delete(refreshToken);

    const tokens = {
      accessToken: generateAccessToken({ sub: user.id, role: user.role }),
      refreshToken: generateRefreshToken({ sub: user.id, role: user.role }),
    };

    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + 30);
    refreshTokens.set(tokens.refreshToken, { userId: user.id, expiresAt });

    res.json(tokens);
  } catch (error) {
    if (error instanceof jwt.JsonWebTokenError) {
      return next(new AppError('Invalid refresh token', 401));
    }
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
    refreshTokens.delete(refreshToken);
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
      return res.json({ message: 'An OTP has been sent to the provided email address' });
    }

    const otp = Math.floor(100000 + Math.random() * 900000).toString();
    const expiresAt = new Date();
    expiresAt.setMinutes(expiresAt.getMinutes() + 10);

    await prisma.otpCode.create({
      data: {
        email,
        otp,
        expiresAt,
      },
    });

    await sendOtpEmail(email, otp);

    res.json({ message: 'If the email exists, an OTP has been sent' });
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

    const secret = process.env.JWT_ACCESS_TOKEN_SECRET;
    if (!secret) {
      return next(new AppError('JWT secret not configured', 500));
    }

    const resetToken = jwt.sign(
      { email, type: 'reset' },
      secret,
      { expiresIn: '15m' },
    );

    res.json({ resetToken });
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

    const secret = process.env.JWT_ACCESS_TOKEN_SECRET;
    if (!secret) {
      return next(new AppError('JWT secret not configured', 500));
    }

    const decoded = jwt.verify(resetToken, secret);
    if (typeof decoded === 'string' || !decoded || typeof decoded !== 'object') {
      return next(new AppError('Invalid or expired reset token', 400));
    }
    const payload = decoded as jwt.JwtPayload & { email: string; type: string };
    if (!payload.email || !payload.type) {
      return next(new AppError('Invalid or expired reset token', 400));
    }

    if (payload.type !== 'reset') {
      return next(new AppError('Invalid reset token', 400));
    }

    const user = await prisma.user.findUnique({
      where: { email: payload.email },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    const hashedPassword = await bcrypt.hash(newPassword, 10);

    await prisma.user.update({
      where: { id: user.id },
      data: { password: hashedPassword, isFirstLogin: false },
    });

    res.json({ message: 'Password reset successfully' });
  } catch (error) {
    if (error instanceof jwt.JsonWebTokenError) {
      return next(new AppError('Invalid or expired reset token', 400));
    }
    next(error);
  }
};

