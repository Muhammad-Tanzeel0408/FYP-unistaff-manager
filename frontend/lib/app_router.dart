import 'package:frontend/features/auth/change_password_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers/auth_provider.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/forgot_password_screen.dart';
import 'features/auth/otp_screen.dart';
import 'features/auth/reset_password_screen.dart';
import 'features/home/home_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/attendance/attendance_screen.dart';
import 'features/leaves/apply_leave_screen.dart';
import 'features/leaves/leave_history_screen.dart';
import 'features/leaves/leave_requests_screen.dart';
import 'features/salary/view_salary_screen.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/employees/employees_screen.dart';
import 'features/employees/current_employees_screen.dart';
import 'features/departments/departments_screen.dart';
import 'features/designations/designations_screen.dart';
import 'features/payroll/payroll_screen.dart';
import 'features/payroll/basic_salaries_screen.dart';
import 'features/payroll/employee_allowances_screen.dart';
import 'features/payroll/employee_deductions_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final isAuthenticated = authState.isAuthenticated;
      final isLoggingIn =
          state.matchedLocation == '/login' ||
          state.matchedLocation.startsWith('/forgot-password') ||
          state.matchedLocation.startsWith('/otp') ||
          state.matchedLocation.startsWith('/reset-password');

      if (!isAuthenticated && !isLoggingIn) {
        return '/login';
      }

      if (isAuthenticated && isLoggingIn) {
        return '/home';
      }

      return null;
    },
    routes: [
            GoRoute(
              path: '/change-password',
              builder: (context, state) => const ChangePasswordScreen(),
            ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/otp',
        builder: (context, state) {
          final email = state.uri.queryParameters['email'] ?? '';
          return OtpScreen(email: email);
        },
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) {
          final resetToken = state.uri.queryParameters['resetToken'] ?? '';
          return ResetPasswordScreen(resetToken: resetToken);
        },
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/attendance',
        builder: (context, state) => const AttendanceScreen(),
      ),
      GoRoute(
        path: '/apply-leave',
        builder: (context, state) => const ApplyLeaveScreen(),
      ),
      GoRoute(
        path: '/leave-history',
        builder: (context, state) => const LeaveHistoryScreen(),
      ),
      GoRoute(
        path: '/leave-requests',
        builder: (context, state) => const LeaveRequestsScreen(),
      ),
      GoRoute(
        path: '/view-salary',
        builder: (context, state) => const ViewSalaryScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/employees',
        builder: (context, state) => const EmployeesScreen(),
      ),
      GoRoute(
        path: '/current-employees',
        builder: (context, state) => const CurrentEmployeesScreen(),
      ),
      GoRoute(
        path: '/departments',
        builder: (context, state) => const DepartmentsScreen(),
      ),
      GoRoute(
        path: '/designations',
        builder: (context, state) => const DesignationsScreen(),
      ),
      GoRoute(
        path: '/payroll',
        builder: (context, state) => const PayrollScreen(),
      ),
      GoRoute(
        path: '/payroll/basic-salaries',
        builder: (context, state) => const BasicSalariesScreen(),
      ),
      GoRoute(
        path: '/payroll/employee-allowances',
        builder: (context, state) => const EmployeeAllowancesScreen(),
      ),
      GoRoute(
        path: '/payroll/employee-deductions',
        builder: (context, state) => const EmployeeDeductionsScreen(),
      ),
    ],
  );
});
