# University Staff Manager - Flutter Android App

A Flutter Android application for managing university staff operations including attendance, leaves, salaries, and employee management.

## Features

- **Authentication**: Login, Forgot Password with OTP, Reset Password
- **Role-based Access Control**: Different modules accessible based on user role
- **Attendance Management**: Check-in/Check-out functionality
- **Leave Management**: Apply leaves, view leave history, approve/reject leave requests
- **Salary Management**: View and manage employee salaries
- **Employee Management**: CRUD operations for employees, departments, and designations
- **Notifications**: View system notifications

## User Roles

- **Normal User**: Profile, Attendance, Apply Leave, Leave History, View Salary, Notifications
- **Director Accounts**: All Normal User modules + Leave Requests, Manage Employees, Manage Departments, Manage Designations
- **HOD/IC/VC/Registrar**: All Normal User modules + Leave Requests
- **Director Accounts**: All Normal User modules + Manage Salaries

## Tech Stack

- **Flutter**: Latest version
- **State Management**: Riverpod
- **Routing**: go_router
- **HTTP Client**: dio
- **Secure Storage**: flutter_secure_storage
- **Date Formatting**: intl

## Project Structure

```
lib/
├── main.dart
├── app_router.dart
├── core/
│   ├── config.dart
│   └── permissions.dart
├── models/
│   ├── user.dart
│   ├── employee.dart
│   ├── department.dart
│   ├── designation.dart
│   ├── leave.dart
│   ├── salary.dart
│   ├── attendance.dart
│   └── notification.dart
├── services/
│   ├── api_service.dart
│   └── storage_service.dart
├── providers/
│   └── auth_provider.dart
├── features/
│   ├── auth/
│   │   ├── login_screen.dart
│   │   ├── forgot_password_screen.dart
│   │   ├── otp_screen.dart
│   │   └── reset_password_screen.dart
│   ├── home/
│   │   └── home_screen.dart
│   ├── profile/
│   │   └── profile_screen.dart
│   ├── attendance/
│   │   └── attendance_screen.dart
│   ├── leaves/
│   │   ├── apply_leave_screen.dart
│   │   ├── leave_history_screen.dart
│   │   └── leave_requests_screen.dart
│   ├── salary/
│   │   ├── view_salary_screen.dart
│   │   └── manage_salaries_screen.dart
│   ├── notifications/
│   │   └── notifications_screen.dart
│   ├── employees/
│   │   └── employees_screen.dart
│   ├── departments/
│   │   └── departments_screen.dart
│   └── designations/
│       └── designations_screen.dart
└── widgets/
    ├── custom_text_field.dart
    └── loading_button.dart
```

## Setup Instructions

### 1. Prerequisites

- Flutter SDK (latest version)
- Android Studio or VS Code with Flutter extensions
- Android device or emulator

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Configure Backend URL

Edit `lib/core/config.dart` and update the `baseUrl`:

```dart
class AppConfig {
  // For Android emulator, use:
  static const String baseUrl = 'http://10.0.2.2:3000/api';
  
  // For physical device, use your computer's IP:
  // static const String baseUrl = 'http://192.168.x.x:3000/api';
  
  // For localhost (if testing on web):
  // static const String baseUrl = 'http://localhost:3000/api';
}
```

**Important Notes:**
- **Android Emulator**: Use `http://10.0.2.2:3000/api` (10.0.2.2 is the special IP that maps to localhost)
- **Physical Device**: Use your computer's local IP address (e.g., `http://192.168.1.100:3000/api`)
- Make sure your backend server is running and accessible

### 4. Run the App

```bash
flutter run
```

Or use Android Studio/VS Code to run the app.

## Backend API Requirements

The app expects the following REST API endpoints:

### Authentication
- `POST /login` - Login with email and password
- `POST /forgot-password` - Send OTP to email
- `POST /verify-otp` - Verify OTP
- `POST /reset-password` - Reset password

### Profile
- `GET /profile` - Get user profile

### Attendance
- `GET /attendance` - Get attendance records
- `POST /attendance/checkin` - Check in
- `POST /attendance/checkout` - Check out

### Leaves
- `GET /leaves` - Get leave applications
- `POST /leaves` - Create leave application
- `PUT /leaves/{id}/approve` - Approve leave
- `PUT /leaves/{id}/reject` - Reject leave

### Employees
- `GET /employees` - Get all employees
- `POST /employees` - Create employee
- `PUT /employees/{id}` - Update employee
- `DELETE /employees/{id}` - Delete employee

### Departments
- `GET /departments` - Get all departments
- `POST /departments` - Create department
- `PUT /departments/{id}` - Update department
- `DELETE /departments/{id}` - Delete department

### Designations
- `GET /designations` - Get all designations
- `POST /designations` - Create designation
- `PUT /designations/{id}` - Update designation
- `DELETE /designations/{id}` - Delete designation

### Salaries
- `GET /salaries` - Get all salaries
- `POST /salaries` - Create salary
- `PUT /salaries/{id}` - Update salary
- `DELETE /salaries/{id}` - Delete salary

### Notifications
- `GET /notifications` - Get all notifications

## API Response Format

### Login Response
```json
{
  "token": "jwt_token_here",
  "user": {
    "id": "user_id",
    "name": "User Name",
    "email": "user@example.com",
    "role": "Employee"
  }
}
```

### Error Response
The app handles errors from the backend. Make sure your backend returns appropriate error messages.

## Security

- Authentication tokens are stored securely using `flutter_secure_storage`
- Tokens are automatically attached to API requests via Authorization header
- All API calls include proper error handling

## Building for Production

### Android APK
```bash
flutter build apk --release
```

### Android App Bundle
```bash
flutter build appbundle --release
```

## Troubleshooting

### Backend Connection Issues

1. **Emulator**: Make sure you're using `10.0.2.2` instead of `localhost`
2. **Physical Device**: 
   - Ensure your device and computer are on the same network
   - Check firewall settings
   - Verify backend server is running
3. **CORS Issues**: If testing on web, ensure backend has CORS enabled

### Common Issues

- **"Network Error"**: Check backend URL in `lib/core/config.dart`
- **"Unauthorized"**: Token might be expired, try logging in again
- **"Module not accessible"**: Check user role and permissions

## License

This project is part of the University Staff Manager System.

## Support

For issues or questions, please contact the development team.
