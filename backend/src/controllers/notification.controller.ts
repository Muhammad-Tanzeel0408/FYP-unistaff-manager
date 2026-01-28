import { Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { AuthRequest } from '../middleware/auth.middleware';
import { AppError } from '../middleware/errorHandler';

const prisma = new PrismaClient();

export const getAll = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const notifications = await prisma.notification.findMany({
      where: { userId: req.user!.id },
      orderBy: { createdAt: 'desc' },
    });
    res.json(notifications);
  } catch (error) {
    next(error);
  }
};

export const markAsRead = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { ids } = req.body;

    await prisma.notification.updateMany({
      where: {
        id: { in: ids },
        userId: req.user!.id,
      },
      data: {
        isRead: true,
      },
    });

    res.json({ message: 'Notifications marked as read' });
  } catch (error) {
    next(error);
  }
};

export const getUnreadCount = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const unreadCount = await prisma.notification.count({
      where: {
        userId: req.user!.id,
        isRead: false,
      },
    });

    res.json({
      unreadCount,
      userId: req.user!.id,
    });
  } catch (error) {
    next(error);
  }
};

export const send = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { title, body, userIds } = req.body;

    if (req.user!.role !== 'HR') {
      return next(new AppError('Only HR can send notifications', 403));
    }

    if (userIds && userIds.length > 0) {
      const notifications = userIds.map((userId: number) => ({
        userId,
        title,
        body,
        isRead: false,
      }));

      await prisma.notification.createMany({
        data: notifications,
      });

      res.json({ message: `Notification sent to ${notifications.length} user(s)` });
    } else {
      const users = await prisma.user.findMany({
        where: { status: 'Active' },
        select: { id: true },
      });

      const notifications = users.map((user) => ({
        userId: user.id,
        title,
        body,
        isRead: false,
      }));

      await prisma.notification.createMany({
        data: notifications,
      });

      res.json({ message: `Notification broadcasted to ${notifications.length} user(s)` });
    }
  } catch (error) {
    next(error);
  }
};

