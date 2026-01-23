class Permissions {
  static bool canAccessModule(String userRole, String module) {
    switch (module) {
      case 'profile':
      case 'attendance':
      case 'notifications':
      case 'view_salary':
        return true; // For all users
      
      case 'apply_leave':
      case 'leave_history':
        return userRole != 'DirectorAccounts'; // All users except DirectorAccounts
      
      case 'leave_requests':
        return ['DirectorAccounts', 'HOD', 'IC', 'VC', 'Registrar'].contains(userRole);
      
      case 'manage_employees':
      case 'manage_departments':
      case 'manage_designations':
      case 'payroll':
        return userRole == 'DirectorAccounts';
      
      default:
        return false;
    }
  }

  static List<String> getAvailableModules(String userRole) {
    final allModules = [
      'profile',
      'attendance',
      'apply_leave',
      'leave_history',
      'view_salary',
      'notifications',
      'leave_requests',
      'manage_employees',
      'manage_departments',
      'manage_designations',
      'payroll',
    ];

    return allModules.where((module) => canAccessModule(userRole, module)).toList();
  }

  static String getModuleName(String module) {
    switch (module) {
      case 'profile':
        return 'Profile';
      case 'attendance':
        return 'Attendance';
      case 'apply_leave':
        return 'Apply Leave';
      case 'leave_history':
        return 'Leave History';
      case 'view_salary':
        return 'View Salary';
      case 'notifications':
        return 'Notifications';
      case 'leave_requests':
        return 'Leave Requests';
      case 'manage_employees':
        return 'Manage Employees';
      case 'manage_departments':
        return 'Manage Departments';
      case 'manage_designations':
        return 'Manage Designations';
      case 'payroll':
        return 'Payroll';
      default:
        return module;
    }
  }

  static String getModuleIcon(String module) {
    switch (module) {
      case 'profile':
        return 'person';
      case 'attendance':
        return 'event';
      case 'apply_leave':
        return 'event_available';
      case 'leave_history':
        return 'history';
      case 'view_salary':
        return 'account_balance_wallet';
      case 'notifications':
        return 'notifications';
      case 'leave_requests':
        return 'assignment';
      case 'manage_employees':
        return 'people';
      case 'manage_departments':
        return 'business';
      case 'manage_designations':
        return 'work';
      case 'payroll':
        return 'payments';
      default:
        return 'folder';
    }
  }
}

