# University Staff Manager - Backend

A production-ready Node.js + TypeScript backend for University Staff Management System using Express.js, Prisma, and Supabase.

## Tech Stack

- **Framework**: Express.js
- **Language**: TypeScript
- **ORM**: Prisma
- **Database**: Supabase PostgreSQL
- **Storage**: Supabase Storage
- **Authentication**: JWT (Access + Refresh Tokens)
- **Validation**: express-validator
- **File Uploads**: Multer
- **PDF Generation**: Puppeteer
- **Email**: Nodemailer

## Features

- ✅ Supabase Auth integration with JWT tokens
- ✅ OTP-based password reset via email
- ✅ Role-based access control (Teacher, HR, HOD, IC, VC, Registrar)
- ✅ Role-based leave approval workflow
- ✅ Employee management with designation history tracking
- ✅ Department and Designation CRUD
- ✅ Leave request management with file attachments
- ✅ Salary slip generation and PDF storage
- ✅ Profile image uploads to Supabase Storage
- ✅ Notifications system
- ✅ Attendance proxy/stub

## API Endpoints

### Authentication

- `POST /api/auth/login` - Login with email and password
- `POST /api/auth/refresh` - Refresh access token
- `POST /api/auth/logout` - Logout (invalidate refresh token)
- `POST /api/auth/forgot` - Request password reset OTP (sends email)
- `POST /api/auth/verify-otp` - Verify OTP and get reset token
- `POST /api/auth/reset` - Reset password with reset token

See [PASSWORD_RESET_FLOW.md](./PASSWORD_RESET_FLOW.md) for detailed password reset documentation with Flutter examples.

### Users

- `GET /api/users/me` - Get current user profile
- `PUT /api/users/me` - Update current user profile

### Employees

- `GET /api/employees` - List employees (with pagination and filters)
- `GET /api/employees/:employeeId` - Get employee details
- `POST /api/employees` - Create new employee (HR, ADMIN)
- `PUT /api/employees/:employeeId` - Update employee (HR, ADMIN)
- `DELETE /api/employees/:employeeId` - Delete employee (ADMIN)

### Departments

- `GET /api/departments` - List all departments
- `GET /api/departments/:id` - Get department details
- `POST /api/departments` - Create department (HR, ADMIN)
- `PUT /api/departments/:id` - Update department (HR, ADMIN)
- `DELETE /api/departments/:id` - Delete department (ADMIN)

### Designations

- `GET /api/designations` - List all designations
- `GET /api/designations/:id` - Get designation details
- `POST /api/designations` - Create designation (HR, ADMIN)
- `PUT /api/designations/:id` - Update designation (HR, ADMIN)
- `DELETE /api/designations/:id` - Delete designation (ADMIN)

### Leaves

- `POST /api/leaves` - Create leave request (with optional file attachment)
- `GET /api/leaves` - List leave requests (filtered by user role)
- `GET /api/leaves/:id` - Get leave request details
- `PUT /api/leaves/:id/approve` - Approve leave request
- `PUT /api/leaves/:id/reject` - Reject leave request

### Salaries

- `GET /api/salary-masters` - List salary masters
- `POST /api/salary-masters` - Create salary master (DIRECTOR_ACCOUNTS, ADMIN)
- `PUT /api/salary-masters/:id` - Update salary master
- `POST /api/salaries/:employeeId/generate-slip` - Generate salary slip PDF
- `GET /api/salaries/slips/:employeeId` - Get employee salary slips

### Notifications

- `GET /api/notifications` - Get user notifications
- `POST /api/notifications/mark-read` - Mark notifications as read
- `POST /api/notifications/send` - Send notification (ADMIN)

### Upload

- `POST /api/upload/profile-image` - Upload profile image (multipart/form-data)

### Attendance

- `GET /api/attendance/:employeeId` - Get attendance records (proxies to external server or returns stub)

## Sample Accounts (from seed)

After running `npm run seed`, you can use these accounts:

- **HR**: `hr@example.com` / `password123`
- **Director Accounts**: `director@example.com` / `password123`
- **User**: `user@example.com` / `password123`

## Example cURL Requests

### Login

```bash
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "password": "password123"
  }'
```

### Get Employees (with JWT)

```bash
curl -X GET http://localhost:3000/api/employees \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### Upload Profile Image

```bash
curl -X POST http://localhost:3000/api/upload/profile-image \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  -F "file=@/path/to/image.jpg" \
  -F "employeeId=EMP001"
```

## Testing

```bash
# Unit tests
npm test

# Test coverage
npm run test:cov
```

## Docker

### Build and Run with Docker Compose

```bash
docker-compose up -d
```

### Build Docker Image

```bash
docker build -t uni-staff-manager-backend .
```

## Project Structure

```
src/
├── controllers/     # Route handlers
├── middleware/      # Auth, validation, error handling
├── routes/         # Route definitions
├── utils/          # Utilities (JWT, Supabase, Email)
└── index.ts        # Application entry point
```

## Security Features

- Passwords hashed with bcrypt (10 rounds)
- JWT tokens with short-lived access tokens and long-lived refresh tokens
- Role-based access control on all endpoints
- Input validation with express-validator
- File upload size and type restrictions
- Service keys kept server-side only (never exposed to clients)

## Supabase Storage Setup

1. Create buckets in Supabase Dashboard:
   - `profiles` (private)
   - `salary-slips` (private)

2. Set bucket policies (if needed):
   - Only service role can upload/read
   - Public access disabled

3. Files are stored with paths:
   - Profiles: `profiles/{employeeId}/{filename}`
   - Salary Slips: `salary-slips/{employeeId}/{year}-{month}.pdf`

## Production Deployment

1. Set strong JWT secrets
2. Configure production database URL
3. Set up proper SMTP for email
4. Configure CORS for your frontend domain
5. Use environment variables for all secrets
6. Run migrations: `npm run prisma:migrate:deploy`
7. Seed initial data if needed: `npm run seed`

## License

MIT

