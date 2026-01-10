## API Endpoints

### Authentication

- `POST /api/auth/login` - Login with email and password
```json
{
    "email": "me@app.com",
    "password": "123456"
}
```
- `POST /api/auth/refresh` - Refresh access token
```json
{
    "refreshToken": "0"
}
```
- `POST /api/auth/logout` - Logout (invalidate refresh token)
```json
{
    "refreshToken": "0"
}
```
- `POST /api/auth/forgot` - Request password reset OTP
```json
{
    "email": "user@app.com"
}
```
- `POST /api/auth/verify-otp` - Verify OTP and get reset token
```json
{
    "email": "me@app.com",
    "otp": "123456"
}
- `POST /api/auth/reset` - Reset password with reset token
```json
{
    "resetToken": "0",
    "newPassword": "123456"
}
```

### Users

- `GET /api/users/me` - Get current user profile
```json
{
    "email": "user@app.com"
}
```
- `PUT /api/users/me` - Update current user profile
```json
{
    "email": "user@app.com"
}
```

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