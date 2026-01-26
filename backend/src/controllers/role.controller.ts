import { Request, Response, NextFunction } from 'express';
import { Role } from '@prisma/client';

export const getRoles = (req: Request, res: Response, next: NextFunction) => {
  try {
    // Return all enum values as an array
    res.json({ roles: Object.values(Role) });
  } catch (error) {
    next(error);
  }
};
