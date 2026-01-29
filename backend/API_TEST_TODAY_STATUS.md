# Today Employee Status API Test

## Endpoint
`GET /api/leaves/today-status`

## Description
This endpoint returns the current status of all employees for today. The status can be either "Leave" or "Present" based on approved leave requests.

## Authentication
Requires authentication token in Authorization header.

## Authorization
Available to all roles: Teacher, DirectorAccounts, HOD, IC, VC, Registrar, HR

## Response Format

```json
{
  "date": "2026-01-29",
  "summary": {
    "totalEmployees": 25,
    "employeesPresent": 22,
    "employeesOnLeave": 3,
    "presentPercentage": 88,
    "leavePercentage": 12
  },
  "departmentWise": [
    {
      "departmentId": 1,
      "departmentName": "Computer Science",
      "employees": [...],
      "summary": {
        "total": 10,
        "present": 8,
        "onLeave": 2
      }
    }
  ],
  "allEmployees": [
    {
      "id": 1,
      "name": "John Doe",
      "email": "john@example.com",
      "role": "Teacher",
      "department": {
        "id": 1,
        "name": "Computer Science"
      },
      "designation": {
        "id": 1,
        "name": "Assistant Professor"
      },
      "status": "Present",
      "leaveDetails": null
    },
    {
      "id": 2,
      "name": "Jane Smith",
      "email": "jane@example.com",
      "role": "Teacher",
      "department": {
        "id": 1,
        "name": "Computer Science"
      },
      "designation": {
        "id": 2,
        "name": "Professor"
      },
      "status": "Leave",
      "leaveDetails": {
        "leaveType": "Casual Leave",
        "isHalfDay": false,
        "fromDate": "2026-01-29T00:00:00.000Z",
        "toDate": "2026-01-30T00:00:00.000Z",
        "reason": "Personal work"
      }
    }
  ]
}
```

## Key Features

1. **Real-time Status**: Shows current day status based on approved leaves only
2. **Department-wise Grouping**: Organizes employees by department with summaries
3. **Detailed Leave Information**: For employees on leave, shows leave type, duration, and reason
4. **Summary Statistics**: Overall attendance percentages and counts
5. **Comprehensive Employee List**: All employees with their basic information and status

## Logic

- Only **approved** leave requests are considered for determining "Leave" status
- Pending or rejected leaves do not affect the status
- An employee is marked as "Leave" if they have an approved leave that covers today's date
- Half-day leaves are also considered as "Leave" status
- All other employees are marked as "Present"

## Use Cases

- Daily attendance monitoring
- HR dashboard for employee presence
- Department-wise attendance tracking
- Leave management overview
- Administrative reporting