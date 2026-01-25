class Employee {
  final String id;
  final String name;
  final String email;
  final String? fatherName;
  final String? gender;
  final String? mobileNumber;
  final String? address;
  final String? domicile;
  final String? cnic;
  final String? departmentId;
  final String? designationId;
  final String? departmentName;
  final String? designationName;
  final String? employeeStatus;
  final String role;
  final String? profileImage;

  Employee({
    required this.id,
    required this.name,
    required this.email,
    this.fatherName,
    this.gender,
    this.mobileNumber,
    this.address,
    this.domicile,
    this.cnic,
    this.departmentId,
    this.designationId,
    this.departmentName,
    this.designationName,
    this.employeeStatus,
    required this.role,
    this.profileImage,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      fatherName: json['fatherName'],
      gender: json['gender'],
      mobileNumber: json['mobileNumber'],
      address: json['address'],
      domicile: json['domicile'],
      cnic: json['cnic'],
      departmentId: json['departmentId']?.toString(),
      designationId: json['designationId']?.toString(),
      departmentName: json['department']?['name'],
      designationName: json['designation']?['name'],
      employeeStatus: json['employeeStatus'],
      role: json['role'] ?? '',
      profileImage: json['profileImagePath'] ?? json['profileImage'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'fatherName': fatherName,
      'gender': gender,
      'mobileNumber': mobileNumber,
      'address': address,
      'domicile': domicile,
      'cnic': cnic,
      'departmentId': departmentId != null ? int.tryParse(departmentId!) : null,
      'designationId': designationId != null ? int.tryParse(designationId!) : null,
      'employeeStatus': employeeStatus,
      'role': role,
    };
  }
}

