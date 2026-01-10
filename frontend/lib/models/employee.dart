class Employee {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? departmentId;
  final String? designationId;
  final String? departmentName;
  final String? designationName;
  final String role;

  Employee({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.departmentId,
    this.designationId,
    this.departmentName,
    this.designationName,
    required this.role,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      departmentId: json['departmentId']?.toString(),
      designationId: json['designationId']?.toString(),
      departmentName: json['departmentName'],
      designationName: json['designationName'],
      role: json['role'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'departmentId': departmentId,
      'designationId': designationId,
      'role': role,
    };
  }
}

