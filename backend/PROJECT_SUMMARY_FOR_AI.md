# University Staff Manager - Backend Project Summary

## Project Overview
A production-ready Node.js + TypeScript backend API for a University Staff Management System. Built with Express.js, Prisma ORM, Supabase (PostgreSQL + Storage + Auth), and designed for a Flutter mobile application.

## Tech Stack
- **Runtime**: Node.js with TypeScript
- **Framework**: Express.js
- **Database**: Supabase PostgreSQL with Prisma ORM
- **Authentication**: Supabase Auth with JWT tokens
- **Storage**: Supabase Storage (for profile images and salary slips)
- **Email**: Nodemailer (SMTP)
- **File Uploads**: Multer
- **PDF Generation**: Puppeteer
- **Validation**: express-validator
- **Testing**: Jest + Supertest

## Project Structure
```
backend/
├── src/
│   ├── controllers/          # Business logic handlers
│   │   ├── auth.controller.ts
│   │   ├── user.controller.ts
│   │   ├── department.controller.ts
│   │   ├── designation.controller.ts
│   │   ├── leave.controller.ts
│   │   ├── salary.controller.ts
│   │   ├── notification.controller.ts
│   │   ├── attendance.controller.ts
│   │   └── upload.controller.ts
│   ├── middleware/           # Express middleware
│   │   ├── auth.middleware.ts       # JWT authentication
│   │   ├── errorHandler.ts          # Global error handling
│   │   └── validateRequest.ts       # Input validation
│   ├── routes/               # API route definitions
│   │   ├── auth.routes.ts
│   │   ├── user.routes.ts
│   │   ├── department.routes.ts
│   │   ├── designation.routes.ts
│   │   ├── leave.routes.ts
│   │   ├── salary.routes.ts
│   │   ├── notification.routes.ts
│   │   ├── attendance.routes.ts
│   │   └── upload.routes.ts
│   ├── utils/                # Utility functions
│   │   ├── jwt.util.ts              # JWT token generation
│   │   ├── supabase.util.ts         # Supabase client
│   │   └── email.util.ts            # Email sending
│   └── index.ts              # Application entry point
├── prisma/
│   ├── schema.prisma         # Database schema
│   ├── seed.ts               # Database seeding
│   └── migrations/           # Database migrations
├── tests/                    # Test files
│   ├── auth.test.ts
│   └── employee.test.ts
├── .env                      # Environment variables
├── package.json              # Dependencies
├── tsconfig.json             # TypeScript config
├── Dockerfile                # Docker configuration
└── docker-compose.yml        # Docker Compose setup
```

## Database Schema (Prisma)

### Core Models

**User** - Employee/Staff information
- id, email, supabaseUserId (links to Supabase Auth)
- role (Teacher, HR, HOD, IC, VC, Registrar)
- status, isFirstLogin
- designationId, departmentId (foreign keys)
- Personal info: name, fatherName, gender, domicile, cnic, dateOfBirth, etc.
- profileImagePath, mobileNumber, address, employeeStatus

**Department**
- id, name, type, status
- Relations: users[]

**Designation**
- id, name, scale, status
- Relations: users[], history[]

**DesignationHistory** - Tracks promotions
- id, userId, designationId, scale, promotionDate, isCurrent

**LeaveRequest** - Leave management with approval workflow
- id, userId, type, fromDate, toDate, reason
- attachmentPath, status, appliedAt
- reviewedBy, reviewComments
- **currentApprover** (role of next approver in chain)

**SalaryStructure** - Salary master data
- id, grade, basic, allowances, deductions
- effectiveAt, isActive

**SalarySlip** - Generated salary slips
- id, salaryMasterId, userId, month, year
- basic, allowances, deductions, netPay
- generatedAt, filePath (PDF in Supabase Storage)

**Notification** - In-app notifications
- id, userId, title, body, isRead, createdAt

**OtpCode** - OTP for password reset
- id, email, otp, expiresAt, used, createdAt

## Key Features

### 1. Authentication & Authorization
- **Supabase Auth Integration**: Users authenticate via Supabase
- **JWT Tokens**: Access tokens (15m) and refresh tokens (7d)
- **OTP-Based Password Reset**: 
  - User requests reset → receives 6-digit OTP via email (expires 10 min)
  - Verifies OTP → receives reset token (expires 15 min)
  - Sets new password → updates in Supabase
- **Role-Based Access Control**: Different permissions for each role

### 2. Role-Based Leave Approval Workflow
**Approval chains based on applicant's role:**
- **Teacher**: HOD → IC → VC → HR
- **Administrative Staff**: HOD → Registrar → IC → VC → HR
- **HOD/Registrar**: IC → VC → HR
- **IC/VC**: HR
- **HR**: Auto-approved

**Flow:**
- Leave request created with `currentApprover` set to first in chain
- Notification sent to all users with that role
- On approval: moves to next approver, creates notifications
- On rejection: flow stops, applicant notified with reason
- On final approval: status changes to "Approved"

### 3. User Management
- Self-service profile updates
- Admin operations (HR/ADMIN roles)
- Profile image upload to Supabase Storage
- Designation history tracking

### 4. Salary Management
- Salary structure (masters) by grade
- Salary slip generation with PDF export
- PDF stored in Supabase Storage
- Puppeteer for PDF generation

### 5. Notifications System
- Created automatically for leave approvals/rejections
- Mark as read functionality
- Admin can send custom notifications

### 6. File Uploads
- Profile images: Supabase Storage (profiles bucket)
- Leave attachments: Supabase Storage
- Salary slips: Supabase Storage (slips bucket)
- Multer for handling multipart/form-data

## API Endpoints Summary

### Authentication
- `POST /api/auth/login` - Login with email/password
- `POST /api/auth/refresh` - Refresh access token
- `POST /api/auth/logout` - Logout
- `POST /api/auth/forgot` - Request password reset OTP
- `POST /api/auth/verify-otp` - Verify OTP, get reset token
- `POST /api/auth/reset` - Reset password with token

### Users
- `GET /api/users/me` - Get current user
- `PUT /api/users/me` - Update current user
- `GET /api/users` - List users (admin)
- `POST /api/users` - Create user (admin)
- `PUT /api/users/:id` - Update user (admin)
- `DELETE /api/users/:id` - Delete user (admin)

### Departments
- `GET /api/departments` - List all
- `POST /api/departments` - Create (HR/ADMIN)
- `PUT /api/departments/:id` - Update (HR/ADMIN)
- `DELETE /api/departments/:id` - Delete (ADMIN)

### Designations
- `GET /api/designations` - List all
- `POST /api/designations` - Create (HR/ADMIN)
- `PUT /api/designations/:id` - Update (HR/ADMIN)
- `DELETE /api/designations/:id` - Delete (ADMIN)

### Leaves
- `POST /api/leaves` - Create leave request
- `GET /api/leaves` - List leaves (with filters: userId, status, pendingForMe)
- `GET /api/leaves/:id` - Get leave details
- `PUT /api/leaves/:id/approve` - Approve (only if currentApprover matches user role)
- `PUT /api/leaves/:id/reject` - Reject (only if currentApprover matches user role)

### Salaries
- `GET /api/salary-masters` - List salary structures
- `POST /api/salary-masters` - Create (DIRECTOR_ACCOUNTS/ADMIN)
- `PUT /api/salary-masters/:id` - Update
- `POST /api/salaries/:userId/generate-slip` - Generate PDF slip
- `GET /api/salaries/slips/:userId` - Get user's slips

### Notifications
- `GET /api/notifications` - Get user notifications
- `POST /api/notifications/mark-read` - Mark as read
- `POST /api/notifications/send` - Send notification (ADMIN)

### Upload
- `POST /api/upload/profile-image` - Upload profile image

### Attendance
- `GET /api/attendance/:userId` - Get attendance (stub/proxy)

## Environment Variables
```env
# Server
PORT=3000
NODE_ENV=development
BACKEND_URL=http://localhost:3000

# JWT
JWT_ACCESS_TOKEN_SECRET=your-secret
JWT_REFRESH_TOKEN_SECRET=your-secret
JWT_ACCESS_TOKEN_EXPIRES=15m
JWT_REFRESH_TOKEN_EXPIRES=7d

# Supabase
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_SERVICE_KEY=your-service-role-key
DATABASE_URL=postgresql://...?pgbouncer=true
DIRECT_URL=postgresql://...
SUPABASE_BUCKET_PROFILES=profiles
SUPABASE_BUCKET_SLIPS=slips

# SMTP (for OTP emails)
SMTP_HOST=smtp.gmail.com
SMTP_PORT=465
SMTP_USER=your-email@gmail.com
SMTP_PASS=your-app-password
```

## Key Implementation Details

### Authentication Flow
1. User logs in with email/password
2. Supabase Auth validates credentials
3. Backend fetches user from local DB
4. Returns JWT access token + refresh token
5. Access token used for subsequent requests
6. Refresh token used to get new access token

### Password Reset Flow
1. User requests reset → `POST /api/auth/forgot`
2. System generates 6-digit OTP, stores in DB (10 min expiry)
3. OTP sent via email
4. User enters OTP → `POST /api/auth/verify-otp`
5. System validates OTP, generates reset token (15 min expiry)
6. Returns reset token to Flutter app
7. User enters new password → `POST /api/auth/reset`
8. System validates token, updates password in Supabase

### Leave Approval Flow
1. User creates leave request
2. System determines approval chain based on user's role
3. Sets `currentApprover` to first role in chain
4. Creates notifications for all users with that role
5. Approver approves → moves to next in chain
6. Repeats until final approval or rejection
7. Notifications sent at each step

### File Upload Flow
1. Client sends multipart/form-data
2. Multer processes file
3. File uploaded to Supabase Storage
4. Path stored in database
5. Files served via Supabase signed URLs

## Security Features
- Passwords managed by Supabase Auth (bcrypt hashing)
- JWT tokens with expiration
- Role-based access control on all endpoints
- Input validation with express-validator
- File upload size and type restrictions
- Service keys kept server-side only
- OTP one-time use and expiration
- Reset token one-time use and expiration

## Development Commands
```bash
# Install dependencies
npm install

# Development server
npm run dev

# Build
npm run build

# Start production
npm start

# Database
npm run prisma:generate      # Generate Prisma client
npm run prisma:migrate       # Run migrations
npm run prisma:studio        # Open Prisma Studio
npm run seed                 # Seed database

# Testing
npm test                     # Run tests
npm run test:cov             # Test coverage

# Linting
npm run lint                 # Run ESLint
npm run format               # Format with Prettier
```

## Docker Support
```bash
# Build and run with Docker Compose
docker-compose up -d

# Build Docker image
docker build -t uni-staff-manager-backend .
```

## Testing
- Jest for unit testing
- Supertest for API testing
- Test files in `tests/` directory
- Sample tests for auth and employee endpoints

## Documentation Files
- `README.md` - Main project documentation
- `API_REFERENCE.md` - Complete API endpoint documentation
- `PASSWORD_RESET_FLOW.md` - Detailed password reset flow
- `FLUTTER_PASSWORD_RESET_GUIDE.md` - Flutter integration guide with code examples
- `PASSWORD_RESET_SUMMARY.md` - Quick reference for password reset

## Sample Data (from seed)
After running `npm run seed`:
- HR user: `hr@example.com` / `password123`
- Director: `director@example.com` / `password123`
- Regular user: `user@example.com` / `password123`

## Key Design Decisions

1. **Supabase for Auth**: Leverages Supabase's built-in authentication instead of custom implementation
2. **OTP-based Reset**: Mobile-friendly password reset without magic links
3. **Role-based Approval**: Flexible leave approval chains based on organizational hierarchy
4. **Prisma ORM**: Type-safe database access with migrations
5. **Supabase Storage**: Centralized file storage with CDN
6. **Notifications**: In-app notification system for workflow updates
7. **JWT Tokens**: Stateless authentication with refresh token rotation

## Common Workflows

### Creating a User
1. Admin calls `POST /api/users` with user data
2. System creates user in Supabase Auth
3. User record created in local DB with supabaseUserId
4. User can login with email/password

### Applying for Leave
1. User creates leave request via `POST /api/leaves`
2. System determines approval chain
3. Notifications sent to first approvers
4. Approvers see pending leaves via `GET /api/leaves?pendingForMe=true`
5. Approver approves/rejects
6. Process continues until final approval or rejection

### Generating Salary Slip
1. Admin calls `POST /api/salaries/:userId/generate-slip`
2. System fetches salary structure and user data
3. Puppeteer generates PDF
4. PDF uploaded to Supabase Storage
5. Record created in database with file path
6. User can download via `GET /api/salaries/slips/:userId`

## Error Handling
- Global error handler middleware
- Custom AppError class for application errors
- Validation errors from express-validator
- Database errors from Prisma
- Supabase errors handled and logged
- Consistent error response format

## Middleware Chain
1. CORS
2. Body parsers (JSON, URL-encoded)
3. Route-specific middleware (auth, validation)
4. Controller
5. Error handler

## Future Enhancements (Not Implemented)
- Rate limiting
- API documentation (Swagger/OpenAPI)
- Caching layer (Redis)
- Background jobs (Bull/Agenda)
- Real-time updates (WebSockets)
- Advanced reporting
- Audit logging
- Multi-tenancy

## Production Deployment Checklist
- [ ] Set strong JWT secrets
- [ ] Configure production database
- [ ] Set up SMTP for emails
- [ ] Configure CORS for frontend domain
- [ ] Enable HTTPS
- [ ] Run database migrations
- [ ] Seed initial data
- [ ] Set up monitoring
- [ ] Configure backups
- [ ] Set up CI/CD
- [ ] Add rate limiting
- [ ] Enable logging
- [ ] Security audit

## Notes for AI Understanding
- This is a REST API backend for a Flutter mobile app
- All authentication goes through Supabase Auth
- Database uses Prisma ORM with PostgreSQL
- Files stored in Supabase Storage buckets
- Leave approval is a multi-step workflow based on roles
- Password reset uses OTP codes sent via email
- Notifications are created automatically for workflow events
- Role-based access control is enforced at route level
- All responses follow consistent JSON format
- Error handling is centralized
- TypeScript provides type safety throughout
