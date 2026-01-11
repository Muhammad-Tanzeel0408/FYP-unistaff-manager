class SalarySlip {
  final String id;
  final String userId;
  final String? userName;
  final int month;
  final int year;
  final double basic;
  final double allowances;
  final double deductions;
  final double netSalary;
  final DateTime? createdAt;
  final String? pdfUrl;

  SalarySlip({
    required this.id,
    required this.userId,
    this.userName,
    required this.month,
    required this.year,
    required this.basic,
    required this.allowances,
    required this.deductions,
    required this.netSalary,
    this.createdAt,
    this.pdfUrl,
  });

  factory SalarySlip.fromJson(Map<String, dynamic> json) {
    return SalarySlip(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? json['user']?['id']?.toString() ?? '',
      userName: json['user']?['name'] ?? json['userName'],
      month: json['month'] ?? 0,
      year: json['year'] ?? 0,
      basic: (json['basic'] ?? 0).toDouble(),
      allowances: (json['allowances'] ?? 0).toDouble(),
      deductions: (json['deductions'] ?? 0).toDouble(),
      netSalary: (json['netSalary'] ?? 0).toDouble(),
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      pdfUrl: json['pdfUrl'],
    );
  }

  String get monthName {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[month - 1];
  }
}

