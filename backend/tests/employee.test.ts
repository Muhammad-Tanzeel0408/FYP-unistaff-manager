import request from 'supertest';
import app from '../src/index';
import { PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcrypt';
import jwt from 'jsonwebtoken';

const prisma = new PrismaClient();

describe('Employee API', () => {
  let adminToken: string;
  let adminUser: any;

  beforeAll(async () => {
    // Create admin user
    const hashedPassword = await bcrypt.hash('password123', 10);
    adminUser = await prisma.user.create({
      data: {
        email: 'admin@test.com',
        password: hashedPassword,
        role: 'ADMIN',
        status: 'Active',
      },
    });

    adminToken = jwt.sign(
      { sub: adminUser.id, role: 'ADMIN' },
      process.env.JWT_ACCESS_TOKEN_SECRET || 'test-secret',
      { expiresIn: process.env.JWT_ACCESS_TOKEN_EXPIRES || '30d' },
    );
  });

  afterAll(async () => {
    if (adminUser) {
      await prisma.user.delete({ where: { id: adminUser.id } });
    }
    await prisma.$disconnect();
  });

  describe('GET /api/employees', () => {
    it('should return employees list', async () => {
      const response = await request(app)
        .get('/api/employees')
        .set('Authorization', `Bearer ${adminToken}`)
        .expect(200);

      expect(response.body).toHaveProperty('data');
      expect(response.body).toHaveProperty('total');
    });

    it('should return 401 without token', async () => {
      await request(app).get('/api/employees').expect(401);
    });
  });
});

