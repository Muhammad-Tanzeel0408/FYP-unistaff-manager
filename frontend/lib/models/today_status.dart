// Models for the Today Status API response
class TodayStatusResponse {
  final String date;
  final StatusSummary summary;
  final List<DepartmentStatus> departmentWise;
  final List<EmployeeStatus> allEmployees;

  TodayStatusResponse({
    required this.date,
    required this.summary,
    required this.departmentWise,
    required this.allEmployees,
  });

  factory TodayStatusResponse.fromJson(Map<String, dynamic> json) {
    return TodayStatusResponse(
      date: json['date'] ?? '',
      summary: StatusSummary.fromJson(json['summary'] ?? {}),
      departmentWise: (json['departmentWise'] as List? ?? [])
          .map((e) => DepartmentStatus.fromJson(e))
          .toList(),
      allEmployees: (json['allEmployees'] as List? ?? [])
          .map((e) => EmployeeStatus.fromJson(e))
          .toList(),
    );
  }
}

class StatusSummary {
  final int totalEmployees;
  final int employeesPresent;
  final int employeesOnLeave;
  final double presentPercentage;
  final double leavePercentage;

  StatusSummary({
    required this.totalEmployees,
    required this.employeesPresent,
    required this.employeesOnLeave,
    required this.presentPercentage,
    required this.leavePercentage,
  });

  factory StatusSummary.fromJson(Map<String, dynamic> json) {
    return StatusSummary(
      totalEmployees: json['totalEmployees'] ?? 0,
      employeesPresent: json['employeesPresent'] ?? 0,
      employeesOnLeave: json['employeesOnLeave'] ?? 0,
      presentPercentage: (json['presentPercentage'] ?? 0).toDouble(),
      leavePercentage: (json['leavePercentage'] ?? 0).toDouble(),
    );
  }
}

class DepartmentStatus {
  final int departmentId;
  final String departmentName;
  final List<EmployeeStatus> employees;
  final DepartmentSummary summary;

  DepartmentStatus({
    required this.departmentId,
    required this.departmentName,
    required this.employees,
    required this.summary,
  });

  factory DepartmentStatus.fromJson(Map<String, dynamic> json) {
    return DepartmentStatus(
      departmentId: json['departmentId'] ?? 0,
      departmentName: json['departmentName'] ?? '',
      employees: (json['employees'] as List? ?? [])
          .map((e) => EmployeeStatus.fromJson(e))
          .toList(),
      summary: DepartmentSummary.fromJson(json['summary'] ?? {}),
    );
  }
}

class DepartmentSummary {
  final int total;
  final int present;
  final int onLeave;

  DepartmentSummary({
    required this.total,
    required this.present,
    required this.onLeave,
  });

  factory DepartmentSummary.fromJson(Map<String, dynamic> json) {
    return DepartmentSummary(
      total: json['total'] ?? 0,
      present: json['present'] ?? 0,
      onLeave: json['onLeave'] ?? 0,
    );
  }
}

class EmployeeStatus {
  final int id;
  final String name;
  final String email;
  final String role;
  final EmployeeDepartment department;
  final EmployeeDesignation designation;
  final String status;
  final LeaveDetails? leaveDetails;

  EmployeeStatus({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.department,
    required this.designation,
    required this.status,
    this.leaveDetails,
  });

  factory EmployeeStatus.fromJson(Map<String, dynamic> json) {
    return EmployeeStatus(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
      department: EmployeeDepartment.fromJson(json['department'] ?? {}),
      designation: EmployeeDesignation.fromJson(json['designation'] ?? {}),
      status: json['status'] ?? '',
      leaveDetails: json['leaveDetails'] != null
          ? LeaveDetails.fromJson(json['leaveDetails'])
          : null,
    );
  }
}

class EmployeeDepartment {
  final int id;
  final String name;

  EmployeeDepartment({
    required this.id,
    required this.name,
  });

  factory EmployeeDepartment.fromJson(Map<String, dynamic> json) {
    return EmployeeDepartment(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
    );
  }
}

class EmployeeDesignation {
  final int id;
  final String name;

  EmployeeDesignation({
    required this.id,
    required this.name,
  });

  factory EmployeeDesignation.fromJson(Map<String, dynamic> json) {
    return EmployeeDesignation(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
    );
  }
}

class LeaveDetails {
  final String leaveType;
  final bool isHalfDay;
  final String fromDate;
  final String toDate;
  final String reason;

  LeaveDetails({
    required this.leaveType,
    required this.isHalfDay,
    required this.fromDate,
    required this.toDate,
    required this.reason,
  });

  factory LeaveDetails.fromJson(Map<String, dynamic> json) {
    return LeaveDetails(
      leaveType: json['leaveType'] ?? '',
      isHalfDay: json['isHalfDay'] ?? false,
      fromDate: json['fromDate'] ?? '',
      toDate: json['toDate'] ?? '',
      reason: json['reason'] ?? '',
    );
  }
}