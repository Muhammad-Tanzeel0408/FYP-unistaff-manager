import 'package:dio/dio.dart';
import '../core/config.dart';
import '../models/user.dart';
import '../models/employee.dart';
import '../models/department.dart';
import '../models/designation.dart';
import '../models/leave.dart';
import '../models/salary.dart';
import '../models/attendance.dart';
import '../models/notification.dart';
import 'storage_service.dart';

class ApiService {
  late Dio _dio;
  final StorageService _storageService = StorageService();

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storageService.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (error, handler) {
          return handler.next(error);
        },
      ),
    );
  }

  // Auth APIs
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _dio.post('/login', data: {
      'email': email,
      'password': password,
    });
    return response.data;
  }

  Future<void> forgotPassword(String email) async {
    await _dio.post('/forgot-password', data: {'email': email});
  }

  Future<void> verifyOtp(String email, String otp) async {
    await _dio.post('/verify-otp', data: {
      'email': email,
      'otp': otp,
    });
  }

  Future<void> resetPassword(String email, String newPassword) async {
    await _dio.post('/reset-password', data: {
      'email': email,
      'password': newPassword,
    });
  }

  // Profile
  Future<User> getProfile() async {
    final response = await _dio.get('/profile');
    return User.fromJson(response.data);
  }

  // Attendance
  Future<List<Attendance>> getAttendance() async {
    final response = await _dio.get('/attendance');
    return (response.data as List)
        .map((json) => Attendance.fromJson(json))
        .toList();
  }

  Future<void> checkIn() async {
    await _dio.post('/attendance/checkin');
  }

  Future<void> checkOut() async {
    await _dio.post('/attendance/checkout');
  }

  // Leaves
  Future<List<Leave>> getLeaves() async {
    final response = await _dio.get('/leaves');
    return (response.data as List)
        .map((json) => Leave.fromJson(json))
        .toList();
  }

  Future<Leave> createLeave(Map<String, dynamic> data) async {
    final response = await _dio.post('/leaves', data: data);
    return Leave.fromJson(response.data);
  }

  Future<void> approveLeave(String leaveId) async {
    await _dio.put('/leaves/$leaveId/approve');
  }

  Future<void> rejectLeave(String leaveId) async {
    await _dio.put('/leaves/$leaveId/reject');
  }

  // Employees
  Future<List<Employee>> getEmployees() async {
    final response = await _dio.get('/employees');
    return (response.data as List)
        .map((json) => Employee.fromJson(json))
        .toList();
  }

  Future<Employee> createEmployee(Map<String, dynamic> data) async {
    final response = await _dio.post('/employees', data: data);
    return Employee.fromJson(response.data);
  }

  Future<Employee> updateEmployee(String id, Map<String, dynamic> data) async {
    final response = await _dio.put('/employees/$id', data: data);
    return Employee.fromJson(response.data);
  }

  Future<void> deleteEmployee(String id) async {
    await _dio.delete('/employees/$id');
  }

  // Departments
  Future<List<Department>> getDepartments() async {
    final response = await _dio.get('/departments');
    return (response.data as List)
        .map((json) => Department.fromJson(json))
        .toList();
  }

  Future<Department> createDepartment(Map<String, dynamic> data) async {
    final response = await _dio.post('/departments', data: data);
    return Department.fromJson(response.data);
  }

  Future<Department> updateDepartment(String id, Map<String, dynamic> data) async {
    final response = await _dio.put('/departments/$id', data: data);
    return Department.fromJson(response.data);
  }

  Future<void> deleteDepartment(String id) async {
    await _dio.delete('/departments/$id');
  }

  // Designations
  Future<List<Designation>> getDesignations() async {
    final response = await _dio.get('/designations');
    return (response.data as List)
        .map((json) => Designation.fromJson(json))
        .toList();
  }

  Future<Designation> createDesignation(Map<String, dynamic> data) async {
    final response = await _dio.post('/designations', data: data);
    return Designation.fromJson(response.data);
  }

  Future<Designation> updateDesignation(String id, Map<String, dynamic> data) async {
    final response = await _dio.put('/designations/$id', data: data);
    return Designation.fromJson(response.data);
  }

  Future<void> deleteDesignation(String id) async {
    await _dio.delete('/designations/$id');
  }

  // Salaries
  Future<List<Salary>> getSalaries() async {
    final response = await _dio.get('/salaries');
    return (response.data as List)
        .map((json) => Salary.fromJson(json))
        .toList();
  }

  Future<Salary> createSalary(Map<String, dynamic> data) async {
    final response = await _dio.post('/salaries', data: data);
    return Salary.fromJson(response.data);
  }

  Future<Salary> updateSalary(String id, Map<String, dynamic> data) async {
    final response = await _dio.put('/salaries/$id', data: data);
    return Salary.fromJson(response.data);
  }

  Future<void> deleteSalary(String id) async {
    await _dio.delete('/salaries/$id');
  }

  // Notifications
  Future<List<AppNotification>> getNotifications() async {
    final response = await _dio.get('/notifications');
    return (response.data as List)
        .map((json) => AppNotification.fromJson(json))
        .toList();
  }
}

