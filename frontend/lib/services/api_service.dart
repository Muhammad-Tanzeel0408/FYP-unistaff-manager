import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../core/config.dart';
import '../core/error_handler.dart';
import '../models/user.dart';
import '../models/employee.dart';
import '../models/department.dart';
import '../models/designation.dart';
import '../models/leave.dart';
import '../models/salary_master.dart';
import '../models/salary.dart';
import '../models/grade.dart';
import '../models/salary_deduction.dart';
import '../models/attendance.dart';
import '../models/notification.dart';
import '../models/allowance.dart';
import '../models/today_status.dart';
import 'storage_service.dart';

class ApiService {

    Future<void> changePassword({
      required String oldPass,
      required String newPass,
      required String confPass,
    }) async {
      await _dio.post(
        '/auth/change-password',
        data: {
          'oldPass': oldPass,
          'newPass': newPass,
          'confPass': confPass,
        },
      );
    }
  late Dio _dio;
  final StorageService _storageService = StorageService();

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Content-Type': 'application/json'},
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
        onResponse: (response, handler) async {
          // Check for error status codes
          if (response.statusCode != null && response.statusCode! >= 400) {
            final error = DioException(
              requestOptions: response.requestOptions,
              response: response,
              type: DioExceptionType.badResponse,
            );
            await ErrorHandler.handleError(error);
            return handler.reject(error);
          }
          return handler.next(response);
        },
        onError: (error, handler) async {
          // Handle all errors globally
          await ErrorHandler.handleError(error);
          return handler.next(error);
        },
      ),
    );
  }

  // Auth APIs
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _dio.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    return response.data;
  }

  Future<Map<String, dynamic>> refreshToken(String refreshToken) async {
    final response = await _dio.post(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
    );
    return response.data;
  }

  Future<void> logout(String refreshToken) async {
    await _dio.post('/auth/logout', data: {'refreshToken': refreshToken});
  }

  Future<void> forgotPassword(String email) async {
    await _dio.post('/auth/forgot', data: {'email': email});
  }

  Future<Map<String, dynamic>> verifyOtp(String email, String otp) async {
    final response = await _dio.post(
      '/auth/verify-otp',
      data: {'email': email, 'otp': otp},
    );
    return response.data;
  }

  Future<void> resetPassword(String resetToken, String newPassword) async {
    await _dio.post(
      '/auth/reset',
      data: {'resetToken': resetToken, 'newPassword': newPassword},
    );
  }

  // Profile
  Future<User> getProfile() async {
    final response = await _dio.get('/users/me');
    return User.fromJson(response.data);
  }

  Future<User> updateProfile({
    Map<String, dynamic>? data,
    PlatformFile? profileImage,
  }) async {
    if (profileImage != null || (data != null && data.isNotEmpty)) {
      final formData = FormData();

      // Add profile image if provided
      if (profileImage != null) {
        if (profileImage.bytes != null) {
          // Web platform - use bytes
          formData.files.add(
            MapEntry(
              'profileImage',
              MultipartFile.fromBytes(profileImage.bytes!, filename: profileImage.name),
            ),
          );
        } else if (profileImage.path != null) {
          // Mobile platform - use path
          formData.files.add(
            MapEntry(
              'profileImage',
              await MultipartFile.fromFile(profileImage.path!, filename: profileImage.name),
            ),
          );
        }
      }

      // Add other fields
      if (data != null) {
        data.forEach((key, value) {
          if (value != null && key != 'profileImage') {
            formData.fields.add(MapEntry(key, value.toString()));
          }
        });
      }

      final response = await _dio.put(
        '/users/me',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return User.fromJson(response.data);
    }

    // Fallback to JSON if no file and no data
    final response = await _dio.put('/users/me', data: data ?? {});
    return User.fromJson(response.data);
  }

  // Attendance
  Future<List<Attendance>> getAttendance(String userId) async {
    final response = await _dio.get('/attendance/$userId');
    if (response.data is List) {
      return (response.data as List)
          .map((json) => Attendance.fromJson(json))
          .toList();
    }
    return [];
  }

  // Leaves
  Future<List<Leave>> getLeaves() async {
    final response = await _dio.get('/leaves?userId=true');
    return _extractList(response.data, (json) => Leave.fromJson(json));
  }

  Future<List<Leave>> getLeaveRequests() async {
    final response = await _dio.get('/leaves?pendingForMe=true');
    return _extractList(response.data, (json) => Leave.fromJson(json));
  }

  Future<Leave> getLeave(String id) async {
    final response = await _dio.get('/leaves/$id');
    return Leave.fromJson(response.data);
  }

  Future<List<String>> getLeaveTypes() async {
    final response = await _dio.get('/leaves/types');
    if (response.data is List) {
      return (response.data as List)
          .map((item) => item['name']?.toString() ?? item.toString())
          .toList();
    }
    return [];
  }

  Future<Leave> createLeave(Map<String, dynamic> data, {PlatformFile? file}) async {
    if (file != null) {
      final formData = FormData();
      
      // Add the file
      if (file.bytes != null) {
        // Web platform - use bytes
        formData.files.add(
          MapEntry(
            'file',
            MultipartFile.fromBytes(file.bytes!, filename: file.name),
          ),
        );
      } else if (file.path != null) {
        // Mobile platform - use path
        formData.files.add(
          MapEntry(
            'file',
            await MultipartFile.fromFile(file.path!, filename: file.name),
          ),
        );
      }
      
      // Add other fields
      data.forEach((key, value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      });
      
      final response = await _dio.post(
        '/leaves',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return Leave.fromJson(response.data);
    } else {
      final response = await _dio.post('/leaves', data: data);
      return Leave.fromJson(response.data);
    }
  }

  Future<void> approveLeave(String leaveId, String reviewComments) async {
    await _dio.put(
      '/leaves/$leaveId/approve',
      data: {'reviewComments': reviewComments},
    );
  }

  Future<void> rejectLeave(String leaveId, String reviewComments) async {
    await _dio.put(
      '/leaves/$leaveId/reject',
      data: {'reviewComments': reviewComments},
    );
  }

  // Leave Balance and Statistics
  Future<Map<String, dynamic>> getLeaveBalance() async {
    final response = await _dio.get('/leaves/getLeaveBalance');
    return response.data;
  }

  Future<Map<String, dynamic>> getLeaveStats() async {
    final response = await _dio.get('/leaves/getLeaveStats');
    return response.data;
  }

  // Helper method to extract list from response (handles pagination)
  List<T> _extractList<T>(
    dynamic responseData,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (responseData is Map && responseData['data'] != null) {
      return (responseData['data'] as List)
          .map((json) => fromJson(json as Map<String, dynamic>))
          .toList();
    }
    if (responseData is List) {
      return responseData
          .map((json) => fromJson(json as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  // Users (Admin Operations)
  Future<List<Employee>> getUsers() async {
    final response = await _dio.get('/users', queryParameters: {
      'limit': 1000,     // Set a very high limit to get all users
      'page': 1,         // Start from first page
      'per_page': 1000,  // Alternative pagination parameter
      'size': 1000,      // Another common pagination parameter
      'all': true,       // Flag to request all records
    });
    return _extractList(response.data, (json) => Employee.fromJson(json));
  }

  Future<Employee> getUser(String id) async {
    final response = await _dio.get('/users/$id');
    return Employee.fromJson(response.data);
  }

  Future<Employee> createUser({
    required Map<String, dynamic> data,
    XFile? profileImage,
  }) async {
    final formData = FormData();

    // Add profile image if provided
    if (profileImage != null) {
      final fileName = profileImage.name;
      final bytes = await profileImage.readAsBytes();
      formData.files.add(
        MapEntry(
          'profileImage',
          MultipartFile.fromBytes(bytes, filename: fileName),
        ),
      );
    }

    // Add other fields
    data.forEach((key, value) {
      if (value != null && key != 'profileImage') {
        formData.fields.add(MapEntry(key, value.toString()));
      }
    });

    final response = await _dio.post(
      '/users',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return Employee.fromJson(response.data);
  }

  Future<Employee> updateUser({
    required String id,
    Map<String, dynamic>? data,
    XFile? profileImage,
  }) async {
    if (profileImage != null || (data != null && data.isNotEmpty)) {
      final formData = FormData();

      // Add profile image if provided
      if (profileImage != null) {
        final fileName = profileImage.name;
        final bytes = await profileImage.readAsBytes();
        formData.files.add(
          MapEntry(
            'profileImage',
            MultipartFile.fromBytes(bytes, filename: fileName),
          ),
        );
      }

      // Add other fields
      if (data != null) {
        data.forEach((key, value) {
          if (value != null && key != 'profileImage') {
            formData.fields.add(MapEntry(key, value.toString()));
          }
        });
      }

      final response = await _dio.put(
        '/users/$id',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return Employee.fromJson(response.data);
    }

    // Fallback to JSON if no file and no data
    final response = await _dio.put('/users/$id', data: data ?? {});
    return Employee.fromJson(response.data);
  }

  Future<void> deleteUser(String id) async {
    await _dio.delete('/users/$id');
  }

  // Upload Profile Image (standalone endpoint)
  Future<String> uploadProfileImage(PlatformFile imageFile, String userId) async {
    final formData = FormData();
    
    if (imageFile.bytes != null) {
      // Web platform - use bytes
      formData.files.add(
        MapEntry(
          'file',
          MultipartFile.fromBytes(imageFile.bytes!, filename: imageFile.name),
        ),
      );
    } else if (imageFile.path != null) {
      // Mobile platform - use path
      formData.files.add(
        MapEntry(
          'file',
          await MultipartFile.fromFile(imageFile.path!, filename: imageFile.name),
        ),
      );
    }
    
    formData.fields.add(MapEntry('userId', userId));

    final response = await _dio.post(
      '/upload/profile-image',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return response.data['url'] ?? response.data['imageUrl'] ?? '';
  }

  // Departments
  Future<List<Department>> getDepartments() async {
    final response = await _dio.get('/departments');
    return _extractList(response.data, (json) => Department.fromJson(json));
  }

  Future<Department> getDepartment(String id) async {
    final response = await _dio.get('/departments/$id');
    return Department.fromJson(response.data);
  }

  Future<Department> createDepartment(Map<String, dynamic> data) async {
    final response = await _dio.post('/departments', data: data);
    return Department.fromJson(response.data);
  }

  Future<Department> updateDepartment(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.put('/departments/$id', data: data);
    return Department.fromJson(response.data);
  }

  Future<void> deleteDepartment(String id) async {
    await _dio.delete('/departments/$id');
  }

  // Designations
  Future<List<Designation>> getDesignations() async {
    final response = await _dio.get('/designations');
    return _extractList(response.data, (json) => Designation.fromJson(json));
  }

  Future<Designation> getDesignation(String id) async {
    final response = await _dio.get('/designations/$id');
    return Designation.fromJson(response.data);
  }

  Future<Designation> createDesignation(Map<String, dynamic> data) async {
    final response = await _dio.post('/designations', data: data);
    return Designation.fromJson(response.data);
  }

  Future<Designation> updateDesignation(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.put('/designations/$id', data: data);
    return Designation.fromJson(response.data);
  }

  Future<void> deleteDesignation(String id) async {
    await _dio.delete('/designations/$id');
  }

  // Grades
  Future<List<Grade>> getGrades() async {
    final response = await _dio.get('/grades');
    return _extractList(response.data, (json) => Grade.fromJson(json));
  }

  Future<Grade> getGrade(String id) async {
    final response = await _dio.get('/grades/$id');
    return Grade.fromJson(response.data);
  }

  Future<Grade> createGrade(Map<String, dynamic> data) async {
    final response = await _dio.post('/grades', data: data);
    return Grade.fromJson(response.data);
  }

  Future<Grade> updateGrade(String id, Map<String, dynamic> data) async {
    final response = await _dio.put('/grades/$id', data: data);
    return Grade.fromJson(response.data);
  }

  Future<void> deleteGrade(String id) async {
    await _dio.delete('/grades/$id');
  }

  // Salary Deductions
  Future<List<SalaryDeduction>> getSalaryDeductions({int? userId}) async {
    final queryParams = <String, dynamic>{};
    if (userId != null) {
      queryParams['userId'] = userId;
    }
    final response = await _dio.get(
      '/salary-deductions',
      queryParameters: queryParams,
    );
    return _extractList(
      response.data,
      (json) => SalaryDeduction.fromJson(json),
    );
  }

  Future<UserDeductionsResponse> getUserDeductions(int userId) async {
    final response = await _dio.get('/salary-deductions/user/$userId');
    return UserDeductionsResponse.fromJson(response.data);
  }

  Future<UserDeductionsResponse> setUserDeductions(
    int userId,
    List<Map<String, dynamic>> deductions, {
    double? basic,
    int? gradeId,
  }) async {
    final data = <String, dynamic>{'deductions': deductions};
    if (basic != null) data['basic'] = basic;
    if (gradeId != null) data['gradeId'] = gradeId;

    final response = await _dio.post(
      '/salary-deductions/user/$userId',
      data: data,
    );
    return UserDeductionsResponse.fromJson(response.data);
  }

  Future<SalaryDeduction> getSalaryDeduction(String id) async {
    final response = await _dio.get('/salary-deductions/$id');
    return SalaryDeduction.fromJson(response.data);
  }

  Future<SalaryDeduction> createSalaryDeduction(
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.post('/salary-deductions', data: data);
    return SalaryDeduction.fromJson(response.data);
  }

  Future<SalaryDeduction> updateSalaryDeduction(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.put('/salary-deductions/$id', data: data);
    return SalaryDeduction.fromJson(response.data);
  }

  Future<void> deleteSalaryDeduction(String id) async {
    await _dio.delete('/salary-deductions/$id');
  }

  // Salary Masters
  Future<List<SalaryMaster>> getSalaryMasters() async {
    final response = await _dio.get('/salary-masters');
    return _extractList(response.data, (json) => SalaryMaster.fromJson(json));
  }

  Future<SalaryMaster> createSalaryMaster(Map<String, dynamic> data) async {
    final response = await _dio.post('/salary-masters', data: data);
    return SalaryMaster.fromJson(response.data);
  }

  Future<SalaryMaster> updateSalaryMaster(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.put('/salary-masters/$id', data: data);
    return SalaryMaster.fromJson(response.data);
  }

  // Salary Slips
  Future<List<SalarySlip>> getSalarySlips(String userId) async {
    final response = await _dio.get('/salaries/slips/$userId');
    return _extractList(response.data, (json) => SalarySlip.fromJson(json));
  }

  Future<SalarySlip> generateSalarySlip(
    String userId,
    int month,
    int year,
  ) async {
    final response = await _dio.post(
      '/salaries/$userId/generate-slip',
      data: {'month': month, 'year': year},
    );
    return SalarySlip.fromJson(response.data);
  }

  // Notifications
  Future<List<AppNotification>> getNotifications() async {
    final response = await _dio.get('/notifications');
    return _extractList(
      response.data,
      (json) => AppNotification.fromJson(json),
    );
  }

  Future<void> markNotificationsRead(List<int> ids) async {
    await _dio.post('/notifications/mark-read', data: {'ids': ids});
  }

  // Allowances
  Future<List<Allowance>> getAllowances({int? salaryStructureId}) async {
    final queryParams = <String, dynamic>{};
    if (salaryStructureId != null) {
      queryParams['salaryStructureId'] = salaryStructureId;
    }
    final response = await _dio.get(
      '/allowances',
      queryParameters: queryParams,
    );
    return _extractList(response.data, (json) => Allowance.fromJson(json));
  }

  Future<UserAllowancesResponse> getUserAllowances(int userId) async {
    final response = await _dio.get('/allowances/user/$userId');
    return UserAllowancesResponse.fromJson(response.data);
  }

  Future<UserAllowancesResponse> setUserAllowances(
    int userId,
    List<Map<String, dynamic>> allowances, {
    double? basic,
    int? gradeId,
  }) async {
    final data = <String, dynamic>{'allowances': allowances};
    if (basic != null) data['basic'] = basic;
    if (gradeId != null) data['gradeId'] = gradeId;

    final response = await _dio.post('/allowances/user/$userId', data: data);
    return UserAllowancesResponse.fromJson(response.data);
  }

  Future<Allowance> getAllowance(String id) async {
    final response = await _dio.get('/allowances/$id');
    return Allowance.fromJson(response.data);
  }

  Future<Allowance> createAllowance(Map<String, dynamic> data) async {
    final response = await _dio.post('/allowances', data: data);
    return Allowance.fromJson(response.data);
  }

  Future<Allowance> updateAllowance(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.put('/allowances/$id', data: data);
    return Allowance.fromJson(response.data);
  }

  Future<void> deleteAllowance(String id) async {
    await _dio.delete('/allowances/$id');
  }

  // Today Status for Current Employees
  Future<TodayStatusResponse> getTodayStatus() async {
    final response = await _dio.get('/leaves/today-status');
    return TodayStatusResponse.fromJson(response.data);
  }
}
