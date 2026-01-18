## API Endpoints

### User Roles and Permissions

The system supports the following roles with their respective permissions:

**Available Roles:**
- `HR` - Human Resources (highest administrative privileges)
- `HOD` - Head of Department
- `Teacher` - Faculty member
- `IC` - In-Charge
- `VC` - Vice Chancellor
- `Registrar` - Administrative registrar

**Permission Levels:**
- **HR**: Full access to all operations (user management, salary, leaves, departments, etc.)
- **HOD/IC/VC/Registrar**: Can view most data and approve leaves based on workflow
- **Teacher**: Can manage own profile, apply for leaves, view own salary slips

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
- `POST /api/users` - Create new user (HR)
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
    "role": "Teacher",
    "email": "user@example.com",
    "password": "password123"
}
```
- `PUT /api/users/:id` - Update user (HR, with optional profile image upload)
```
Form Data (multipart/form-data):
- profileImage: (optional, image file - jpeg, png, jpg, webp, max 5MB)
- name: (optional) "John Doe"
- designationId: (optional) 1
- departmentId: (optional) 1
- ... (all other user fields)
```
- `DELETE /api/users/:id` - Delete user (HR)

### Departments

- `GET /api/departments` - List all departments
- `GET /api/departments/:id` - Get department details
- `POST /api/departments` - Create department (HR)
```json
{
    "name": "Computer Science",
    "type": "Academic",
    "status": "Active"
}
```
- `PUT /api/departments/:id` - Update department (HR)
```json
{
    "name": "Computer Science",
    "type": "Academic",
    "status": "Active"
}
```
- `DELETE /api/departments/:id` - Delete department (HR)

### Designations

- `GET /api/designations` - List all designations
- `GET /api/designations/:id` - Get designation details
- `POST /api/designations` - Create designation (HR)
```json
{
    "id": 1,
    "name": "Professor",
    "scale": "BPS-21",
    "status": "Active"
}
```
- `PUT /api/designations/:id` - Update designation (HR)
```json
{
    "name": "Associate Professor",
    "scale": "BPS-20",
    "status": "Active"
}
```
- `DELETE /api/designations/:id` - Delete designation (HR)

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
    "leaveTypeId": 2,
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
- `GET /api/leaves/types` - Get all leave types
- `GET /api/leaves/policies` - Get all leave policies
- `GET /api/leaves/getLeaveStats` - Get current user's leave statistics (consumed, pending, remaining by type)
- `GET /api/leaves/getLeaveBalance` - Get current user's simple leave balance summary

**Leave Statistics Response:**
```json
{
    "year": 2024,
    "user": {
        "id": 1,
        "name": "John Doe",
        "department": "Computer Science",
        "designation": "Assistant Professor",
        "gender": "Male"
    },
    "overallSummary": {
        "totalLeaveTypes": 8,
        "totalConsumedDays": 15,
        "totalPendingDays": 3,
        "totalRemainingDays": 82,
        "totalLeavesTaken": 3,
        "totalPendingLeaves": 1
    },
    "leaveTypeStats": [
        {
            "leaveType": {
                "id": 1,
                "name": "Casual Leave"
            },
            "policy": {
                "id": 1,
                "totalAllowedDays": 20,
                "eligibility": "For All Employees",
                "departmentType": "For All Department Types",
                "isFullPaid": true,
                "isHalfPaid": false,
                "canBeShortLeave": true,
                "canBeFullLeave": true
            },
            "statistics": {
                "totalAllowedDays": 20,
                "consumedDays": 5,
                "pendingDays": 3,
                "remainingDays": 12,
                "totalLeavesTaken": 2,
                "pendingLeaves": 1
            },
            "recentLeaves": [
                {
                    "id": 1,
                    "fromDate": "2024-02-15T00:00:00.000Z",
                    "toDate": "2024-02-17T00:00:00.000Z",
                    "reason": "Personal work",
                    "status": "Pending",
                    "appliedAt": "2024-02-10T00:00:00.000Z",
                    "reviewComments": null
                }
            ]
        }
    ]
}
```

**Leave Balance Summary Response:**
```json
{
    "year": 2024,
    "summary": {
        "totalAllowedDays": 100,
        "consumedDays": 15,
        "pendingDays": 3,
        "remainingDays": 82,
        "totalLeavesTaken": 3,
        "pendingLeaves": 1,
        "rejectedLeaves": 0
    }
}
```

**Available Leave Types (seeded):**
- Earned Leave
- Casual Leave  
- Sick Leave
- Study Leave
- Maternity Leave
- Duty Leave
- Disability Leave
- Extraordinary Leave
- Special Leave
- Foreign Service Leave
- Sabbatical Leave
- Summer Leave

### Leave Types

- `GET /api/leave-types` - List all leave types
- `GET /api/leave-types/:id` - Get leave type details (with policies and recent leaves)
- `POST /api/leave-types` - Create leave type (HR)
```json
{
    "name": "Sick Leave"
}
```
- `PUT /api/leave-types/:id` - Update leave type (HR)
```json
{
    "name": "Medical Leave"
}
```
- `DELETE /api/leave-types/:id` - Delete leave type (HR)

### Leave Policies

- `GET /api/leave-policies` - List all leave policies
- `GET /api/leave-policies/:id` - Get leave policy details
- `POST /api/leave-policies` - Create leave policy (HR)
```json
{
    "leaveTypeId": 1,
    "noOfDays": 30,
    "eligibility": "For All Employees",
    "description": "Annual sick leave allowance",
    "departmentType": "For All Department Types",
    "isForMale": true,
    "isForFemale": true,
    "canBeShortLeave": true,
    "canBeFullLeave": true,
    "isFullPaid": true,
    "isHalfPaid": false
}
```
- `PUT /api/leave-policies/:id` - Update leave policy (HR)
- `DELETE /api/leave-policies/:id` - Delete leave policy (HR)

### Salaries

**Salary Structure with Allowances:**
The salary system now supports individual allowances that can be either fixed amounts or percentage-based calculations.

- `GET /api/salary-masters` - List salary masters (includes allowances)
- `POST /api/salary-masters` - Create salary master with allowances (HR)
```json
{
    "grade": "BPS-21",
    "basic": 100000.00,
    "deductions": 5000.00,
    "effectiveAt": "2024-01-01T00:00:00.000Z",
    "isActive": true,
    "allowances": [
        {
            "name": "House Rent Allowance",
            "amount": 20000.00,
            "isPercentage": false
        },
        {
            "name": "Medical Allowance",
            "amount": 10,
            "isPercentage": true
        }
    ]
}
```
- `PUT /api/salary-masters/:id` - Update salary master with allowances (HR)
```json
{
    "grade": "BPS-21",
    "basic": 110000.00,
    "deductions": 5000.00,
    "effectiveAt": "2024-01-01T00:00:00.000Z",
    "isActive": true,
    "allowances": [
        {
            "name": "House Rent Allowance",
            "amount": 25000.00,
            "isPercentage": false
        }
    ]
}
```
- `POST /api/salaries/:userId/generate-slip` - Generate salary slip PDF with detailed allowance breakdown (HR)
```json
{
    "month": 1,
    "year": 2024
}
```
- `GET /api/salaries/slips/:userId` - Get employee salary slips (includes allowance details)

**Enhanced Salary Slip Response:**
```json
{
    "id": 1,
    "month": 1,
    "year": 2024,
    "basic": 100000.00,
    "totalAllowances": 30000.00,
    "deductions": 5000.00,
    "netPay": 125000.00,
    "generatedAt": "2024-01-01T00:00:00.000Z",
    "filePath": "salary-slips/1/2024-01.pdf",
    "signedUrl": "https://...",
    "allowances": [
        {
            "id": 1,
            "amount": 20000.00,
            "allowance": {
                "id": 1,
                "name": "House Rent Allowance",
                "isPercentage": false
            }
        },
        {
            "id": 2,
            "amount": 10000.00,
            "allowance": {
                "id": 2,
                "name": "Medical Allowance",
                "isPercentage": true
            }
        }
    ]
}
```

### Allowances

**Individual Allowance Management:**
Allowances are now managed separately and can be associated with salary structures.

- `GET /api/allowances` - List all allowances
  - Query params:
    - `salaryStructureId`: Filter by salary structure ID
- `GET /api/allowances/salary-structure/:id` - Get allowances for specific salary structure
- `GET /api/allowances/:id` - Get allowance details
- `POST /api/allowances` - Create allowance (HR)
```json
{
    "salaryStructureId": 1,
    "name": "Transport Allowance",
    "amount": 5000.00,
    "isPercentage": false
}
```
- `PUT /api/allowances/:id` - Update allowance (HR)
```json
{
    "name": "Transport Allowance",
    "amount": 7000.00,
    "isPercentage": false
}
```
- `DELETE /api/allowances/:id` - Delete allowance (HR)

### Notifications

- `GET /api/notifications` - Get user notifications
- `POST /api/notifications/mark-read` - Mark notifications as read
```json
{
    "ids": [1, 2, 3]
}
```
- `POST /api/notifications/send` - Send notification (HR)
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