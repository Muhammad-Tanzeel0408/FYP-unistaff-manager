class User {
  final String id;
  final String name;
  final String email;
  final String role;
  final String address;
  final String fatherName;
  final String gender;
  final String mobileNumber;
  final String cnic;
  final String domicile;
  final String? designationName;
  final String? profileImagePath;
  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.gender,
    required this.mobileNumber,
    required this.cnic,
    required this.domicile,
    required this.address,
    required this.fatherName,
    this.designationName,
    this.profileImagePath,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
      address: json['address'] ?? '',
      fatherName: json['fatherName'] ?? '',
      gender: json['gender'] ?? '',
      mobileNumber: json['mobileNumber'] ?? '',
      cnic: json['cnic'] ?? '',
      domicile: json['domicile'] ?? '',
      designationName: json['designation']?['name'] ?? '',
      profileImagePath: json['profileImagePath'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'address': address,
      'fatherName': fatherName,
      'gender': gender,
      'mobileNumber': mobileNumber,
      'cnic': cnic,
      'domicile': domicile,
      'designationName': designationName,
      'profileImagePath': profileImagePath,
    };
  }
}

