class Salary {
  final String id;
  final String employeeId;
  final String employeeName;
  final double basicSalary;
  final double? allowances;
  final double? deductions;
  final double netSalary;
  final String month;
  final int year;
  final DateTime? paidDate;
  final String status; // pending, paid

  Salary({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.basicSalary,
    this.allowances,
    this.deductions,
    required this.netSalary,
    required this.month,
    required this.year,
    this.paidDate,
    required this.status,
  });

  factory Salary.fromJson(Map<String, dynamic> json) {
    return Salary(
      id: json['id']?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? '',
      employeeName: json['employeeName'] ?? '',
      basicSalary: (json['basicSalary'] ?? 0).toDouble(),
      allowances: json['allowances']?.toDouble(),
      deductions: json['deductions']?.toDouble(),
      netSalary: (json['netSalary'] ?? 0).toDouble(),
      month: json['month'] ?? '',
      year: json['year'] ?? 0,
      paidDate: json['paidDate'] != null ? DateTime.parse(json['paidDate']) : null,
      status: json['status'] ?? 'pending',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'employeeId': employeeId,
      'basicSalary': basicSalary,
      'allowances': allowances,
      'deductions': deductions,
      'month': month,
      'year': year,
    };
  }
}

