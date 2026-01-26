import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import { errorHandler } from './middleware/errorHandler';
import { authRoutes } from './routes/auth.routes';
import { userRoutes } from './routes/user.routes';
import { departmentRoutes } from './routes/department.routes';
import { designationRoutes } from './routes/designation.routes';
import { leaveRoutes } from './routes/leave.routes';
import { leaveTypeRoutes } from './routes/leaveType.routes';
import { leavePolicyRoutes } from './routes/leavePolicy.routes';
import { salaryRoutes } from './routes/salary.routes';
import { allowanceRoutes } from './routes/allowance.routes';
import { gradesRoutes } from './routes/grades.routes';
import { salaryDeductionRoutes } from './routes/salaryDeduction.routes';
import { notificationRoutes } from './routes/notification.routes';
import { attendanceRoutes } from './routes/attendance.routes';
import { uploadRoutes } from './routes/upload.routes';
import { initializeSupabase } from './utils/supabase.util';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 3000;

// Initialize Supabase - do not proceed until initialized
(async () => {
  try {
    await initializeSupabase();
    console.log('✓ Supabase initialized');

    // Middleware (only set up after Supabase is initialized)
    app.use(cors());
    app.use(express.json());
    app.use(express.urlencoded({ extended: true }));

    // Health check
    app.get('/health', (req, res) => {
      res.json({ status: 'ok', timestamp: new Date().toISOString() });
    });

    // Routes (only set up after Supabase is initialized)
    app.use('/api/auth', authRoutes);
    app.use('/api/users', userRoutes);
    app.use('/api/departments', departmentRoutes);
    app.use('/api/designations', designationRoutes);
    app.use('/api/leaves', leaveRoutes);
    app.use('/api/leave-types', leaveTypeRoutes);
    app.use('/api/leave-policies', leavePolicyRoutes);
    app.use('/api', salaryRoutes);
    app.use('/api/allowances', allowanceRoutes);
    app.use('/api/grades', gradesRoutes);
    app.use('/api/salary-deductions', salaryDeductionRoutes);
    app.use('/api/notifications', notificationRoutes);
    app.use('/api/attendance', attendanceRoutes);
    app.use('/api/upload', uploadRoutes);
    app.use('/api/roles', require('./routes/role.routes').roleRoutes);

    // Error handler
    app.use(errorHandler);

    // Start server (only after Supabase is initialized)
    app.listen(PORT, () => {
      console.log(`Server running on http://localhost:${PORT}`);
    });
  } catch (error) {
    console.error('Supabase initialization failed:', error);
    process.exit(1);
  }
})();

export default app;
