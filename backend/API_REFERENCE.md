## API Endpoints

### Authentication

**Password Reset Flow (OTP-based):**
1. User requests password reset via `POST /api/auth/forgot` with email
2. System generates 6-digit OTP and sends via email (expires in 10 minutes)
3. User enters OTP in Flutter app → `POST /api/auth/verify-otp`
4. System validates OTP and returns a reset token (expires in 15 minutes)
5. User enters new password in Flutter app → `POST /api/auth/reset`
6. System updates password in Supabase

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
- `POST /api/auth/forgot` - Request password reset OTP (sends email)
```json
{
    "email": "user@app.com"
}
```
- `POST /api/auth/verify-otp` - Verify OTP and get reset token
```json
{
    "email": "user@app.com",
    "otp": "123456"
}
```
Response:
```json
{
    "message": "OTP verified successfully",
    "resetToken": "abc123...",
    "email": "user@app.com"
}
```
- `POST /api/auth/reset` - Reset password with reset token
```json
{
    "resetToken": "abc123...",
    "email": "user@app.com",
    "newPassword": "newpassword123"
}
```

### Users

**Self-Service:**
- `GET /api/users/me` - Get current user profile
- `PUT /api/users/me` - Update current user profile (with optional profile image upload)
```
Form Data (multipart/form-data):
- profileImage: (optional, image file - jpeg, png, jpg, webp, max 5MB)
- email: (optional) "user@example.com"
- name: (optional) "John Doe"
- fatherName: (optional) "Father Name"
- mobileNumber: (optional) "03001234567"
- address: (optional) "Address"
```

**Admin Operations:**
- `GET /api/users` - List all users (with pagination and filters)
- `GET /api/users/:id` - Get user details
- `POST /api/users` - Create new user (HR, ADMIN)
```json
{
    "name": "John Doe",
    "fatherName": "Father Name",
    "gender": "Male",
    "designationId": 1,
    "departmentId": 1,
    "domicile": "City",
    "cnic": "12345-1234567-1",
    "mobileNumber": "03001234567",
    "address": "Address",
    "employeeStatus": "Active",
    "role": "USER",
    "email": "user@example.com",
    "password": "password123"
}
```
- `PUT /api/users/:id` - Update user (HR, ADMIN, with optional profile image upload)
```
Form Data (multipart/form-data):
- profileImage: (optional, image file - jpeg, png, jpg, webp, max 5MB)
- name: (optional) "John Doe"
- designationId: (optional) 1
- departmentId: (optional) 1
- ... (all other user fields)
```
- `DELETE /api/users/:id` - Delete user (ADMIN)

### Departments

- `GET /api/departments` - List all departments
- `GET /api/departments/:id` - Get department details
- `POST /api/departments` - Create department (HR, ADMIN)
```json
{
    "name": "Computer Science",
    "type": "Academic",
    "status": "Active"
}
```
- `PUT /api/departments/:id` - Update department (HR, ADMIN)
```json
{
    "name": "Computer Science",
    "type": "Academic",
    "status": "Active"
}
```
- `DELETE /api/departments/:id` - Delete department (ADMIN)

### Designations

- `GET /api/designations` - List all designations
- `GET /api/designations/:id` - Get designation details
- `POST /api/designations` - Create designation (HR, ADMIN)
```json
{
    "id": 1,
    "name": "Professor",
    "scale": "BPS-21",
    "status": "Active"
}
```
- `PUT /api/designations/:id` - Update designation (HR, ADMIN)
```json
{
    "name": "Associate Professor",
    "scale": "BPS-20",
    "status": "Active"
}
```
- `DELETE /api/designations/:id` - Delete designation (ADMIN)

### Leaves

**Leave Approval Flow:**
The system implements a role-based approval workflow:
- **Teacher**: HOD → IC → VC → HR
- **Administrative Staff**: HOD → Registrar → IC → VC → HR
- **HOD/Registrar**: IC → VC → HR
- **IC/VC**: HR
- **HR**: Auto-approved (no approval needed)

When a leave is approved by one role, it automatically moves to the next approver in the chain. If rejected at any stage, the applicant is notified and the flow stops.

- `POST /api/leaves` - Create leave request (with optional file attachment)
```json
{
    "userId": 1,
    "type": "Sick Leave",
    "fromDate": "2024-01-01T00:00:00.000Z",
    "toDate": "2024-01-05T00:00:00.000Z",
    "reason": "Medical emergency"
}
```
- `GET /api/leaves` - List leave requests
  - Query params:
    - `userId`: Filter by user ID
    - `status`: Filter by status (Pending, Approved, Rejected)
    - `pendingForMe=true`: Show only leaves pending for current user's role approval
    - `limit`: Number of records (default: 10)
    - `offset`: Pagination offset (default: 0)
- `GET /api/leaves/:id` - Get leave request details
- `PUT /api/leaves/:id/approve` - Approve leave request (only if currentApprover matches user's role)
```json
{
    "reviewComments": "Approved"
}
```
- `PUT /api/leaves/:id/reject` - Reject leave request (only if currentApprover matches user's role)
```json
{
    "reviewComments": "Reason for rejection"
}
```

### Salaries

- `GET /api/salary-masters` - List salary masters
- `POST /api/salary-masters` - Create salary master (DIRECTOR_ACCOUNTS, ADMIN)
```json
{
    "grade": "BPS-21",
    "basic": 100000.00,
    "allowances": 20000.00,
    "deductions": 5000.00,
    "effectiveAt": "2024-01-01T00:00:00.000Z",
    "isActive": true
}
```
- `PUT /api/salary-masters/:id` - Update salary master
```json
{
    "grade": "BPS-21",
    "basic": 110000.00,
    "allowances": 25000.00,
    "deductions": 5000.00,
    "effectiveAt": "2024-01-01T00:00:00.000Z",
    "isActive": true
}
```
- `POST /api/salaries/:userId/generate-slip` - Generate salary slip PDF
```json
{
    "month": 1,
    "year": 2024
}
```
- `GET /api/salaries/slips/:userId` - Get employee salary slips

### Notifications

- `GET /api/notifications` - Get user notifications
- `POST /api/notifications/mark-read` - Mark notifications as read
```json
{
    "ids": [1, 2, 3]
}
```
- `POST /api/notifications/send` - Send notification (ADMIN)
```json
{
    "title": "Notification Title",
    "body": "Notification body text",
    "userIds": [1, 2, 3]
}
```

### Upload

- `POST /api/upload/profile-image` - Upload profile image (multipart/form-data)
```
Form Data:
- file: (image file - jpeg, png, jpg, webp, max 5MB)
- userId: 1
```
**Note:** Profile images can also be uploaded via `PUT /api/users/me` or `PUT /api/users/:id` endpoints.

### Attendance

- `GET /api/attendance/:userId` - Get attendance records (proxies to external server or returns stub)