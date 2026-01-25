## API Endpoints

### Authentication

- `POST /api/auth/login`
```json
{
    "email": "me@app.com",
    "password": "123456"
}
```

- `POST /api/auth/refresh`
```json
{
    "refreshToken": "token"
}
```

- `POST /api/auth/logout`
```json
{
    "refreshToken": "token"
}
```

- `POST /api/auth/forgot`
```json
{
    "email": "user@app.com"
}
```

- `POST /api/auth/verify-otp`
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

- `POST /api/auth/reset`
```json
{
    "resetToken": "abc123...",
    "email": "user@app.com",
    "newPassword": "newpassword123"
}
```

### Users

- `GET /api/users/me`
- `PUT /api/users/me` (multipart/form-data)
```
profileImage: (image file)
email, name, fatherName, mobileNumber, address
```

- `GET /api/users` - Query: `limit`, `offset`
- `GET /api/users/:id`

- `POST /api/users` (DirectorAccounts, multipart/form-data)
```
profileImage: (image file, optional)
name, fatherName, gender, designationId, departmentId, domicile, cnic,
mobileNumber, address, employeeStatus, role, email, password
```

- `PUT /api/users/:id` (DirectorAccounts, multipart/form-data)
- `DELETE /api/users/:id` (DirectorAccounts)

### Departments

- `GET /api/departments`
- `GET /api/departments/:id`

- `POST /api/departments` (DirectorAccounts)
```json
{
    "name": "Computer Science",
    "type": "Academic",
    "status": "Active"
}
```

- `PUT /api/departments/:id` (DirectorAccounts)
- `DELETE /api/departments/:id` (DirectorAccounts)

### Designations

- `GET /api/designations`
- `GET /api/designations/:id`

- `POST /api/designations` (DirectorAccounts)
```json
{
    "id": 1,
    "name": "Professor",
    "scale": "BPS-21",
    "status": "Active"
}
```

- `PUT /api/designations/:id` (DirectorAccounts)
- `DELETE /api/designations/:id` (DirectorAccounts)

### Leaves

- `POST /api/leaves` (multipart/form-data with optional file)
```json
{
    "userId": 1,
    "leaveType": "Casual Leave",
    "fromDate": "2024-01-01T00:00:00.000Z",
    "toDate": "2024-01-05T00:00:00.000Z",
    "reason": "Medical emergency",
    "isHalfDay": false
}
```

- `GET /api/leaves` - Query: `userId`, `status`, `pendingForMe`, `limit`, `offset`
- `GET /api/leaves/:id`
- `GET /api/leaves/types`
- `GET /api/leaves/policies`
- `GET /api/leaves/getLeaveStats`
- `GET /api/leaves/getLeaveBalance`

- `PUT /api/leaves/:id/approve`
```json
{
    "reviewComments": "Approved"
}
```

- `PUT /api/leaves/:id/reject`
```json
{
    "reviewComments": "Reason for rejection"
}
```

### Leave Types

- `GET /api/leave-types`
- `GET /api/leave-types/:id`

- `POST /api/leave-types` (DirectorAccounts)
```json
{
    "name": "Sick Leave"
}
```

- `PUT /api/leave-types/:id` (DirectorAccounts)
```json
{
    "name": "Medical Leave"
}
```

- `DELETE /api/leave-types/:id` (DirectorAccounts)

### Leave Policies

- `GET /api/leave-policies`
- `GET /api/leave-policies/:id`

- `POST /api/leave-policies` (DirectorAccounts)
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

- `PUT /api/leave-policies/:id` (DirectorAccounts)
- `DELETE /api/leave-policies/:id` (DirectorAccounts)

### Grades

- `GET /api/grades`
- `GET /api/grades/:id`

- `POST /api/grades` (DirectorAccounts)
```json
{
    "name": "BPS-20"
}
```

- `PUT /api/grades/:id` (DirectorAccounts)
```json
{
    "name": "BPS-20"
}
```

- `DELETE /api/grades/:id` (DirectorAccounts)

### Salaries

- `GET /api/salary/salary-masters`

- `POST /api/salary/salary-masters` (DirectorAccounts)
```json
{
    "gradeId": 1,
    "userId": null,
    "basic": 100000.00,
    "effectiveAt": "2024-01-01T00:00:00.000Z",
    "isActive": true,
    "allowances": [
        { "name": "House Rent Allowance", "amount": 20000.00, "isPercentage": false }
    ]
}
```

- `PUT /api/salary/salary-masters/:id` (DirectorAccounts)

- `POST /api/salary/salaries/:userId/generate-slip` (DirectorAccounts)
```json
{
    "month": 1,
    "year": 2024
}
```

- `GET /api/salary/salaries/slips/:userId`

### Allowances

- `GET /api/allowances` - Query: `salaryStructureId` (DirectorAccounts)
- `GET /api/allowances/salary-structure/:salaryStructureId` (DirectorAccounts)
- `GET /api/allowances/:id` (DirectorAccounts)

- `GET /api/allowances/user/:userId` (DirectorAccounts)
Response:
```json
{
    "userId": 1,
    "salaryStructure": {
        "id": 1,
        "basic": 100000.00,
        "grade": { "id": 1, "name": "BPS-18" },
        "effectiveAt": "2024-01-01T00:00:00.000Z"
    },
    "allowances": [
        { "id": 1, "name": "House Rent Allowance", "amount": 20000.00, "isPercentage": false }
    ]
}
```

- `POST /api/allowances/user/:userId` (DirectorAccounts)
```json
{
    "allowances": [
        { "name": "House Rent Allowance", "amount": 20000.00, "isPercentage": false },
        { "name": "Medical Allowance", "amount": 10, "isPercentage": true }
    ],
    "basic": 100000.00,
    "gradeId": 1
}
```

- `POST /api/allowances` (DirectorAccounts)
```json
{
    "salaryStructureId": 1,
    "name": "Transport Allowance",
    "amount": 5000.00,
    "isPercentage": false
}
```

- `PUT /api/allowances/:id` (DirectorAccounts)
- `DELETE /api/allowances/:id` (DirectorAccounts)

### Salary Deductions

- `GET /api/salary-deductions`
- `GET /api/salary-deductions/:id`

- `GET /api/salary-deductions/user/:userId` (DirectorAccounts)
Response:
```json
{
    "userId": 1,
    "salaryStructure": {
        "id": 1,
        "basic": 100000.00,
        "grade": { "id": 1, "name": "BPS-18" },
        "effectiveAt": "2024-01-01T00:00:00.000Z"
    },
    "deductions": [
        { "id": 1, "type": "Tax", "name": "Income Tax", "amount": 10, "isPercentage": true }
    ]
}
```

- `POST /api/salary-deductions/user/:userId` (DirectorAccounts)
```json
{
    "deductions": [
        { "type": "Tax", "name": "Income Tax", "amount": 10, "isPercentage": true },
        { "type": "ProvidentFund", "name": "General Provident Fund", "amount": 5, "isPercentage": true }
    ],
    "basic": 100000.00,
    "gradeId": 1
}
```

- `POST /api/salary-deductions` (DirectorAccounts)
```json
{
    "salaryStructureId": 1,
    "type": "Tax",
    "name": "Income Tax",
    "amount": 10,
    "isPercentage": true
}
```

- `PUT /api/salary-deductions/:id` (DirectorAccounts)
- `DELETE /api/salary-deductions/:id` (DirectorAccounts)

### Notifications

- `GET /api/notifications`

- `POST /api/notifications/mark-read`
```json
{
    "ids": [1, 2, 3]
}
```

- `POST /api/notifications/send` (DirectorAccounts)
```json
{
    "title": "Notification Title",
    "body": "Notification body text",
    "userIds": [1, 2, 3]
}
```

### Upload

- `POST /api/upload/profile-image` (multipart/form-data)
```
file: (image file)
userId: 1
```

### Attendance

- `GET /api/attendance/:userId`
