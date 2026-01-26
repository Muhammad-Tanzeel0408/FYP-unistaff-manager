import { Router } from 'express';
import { authenticate } from '../middleware/auth.middleware';
import * as roleController from '../controllers/role.controller';

export const roleRoutes = Router();

roleRoutes.use(authenticate);

roleRoutes.get('/', roleController.getRoles);
