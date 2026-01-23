class SalarySlipGrade {
  final int id;
  final String name;

  SalarySlipGrade({required this.id, required this.name});

  factory SalarySlipGrade.fromJson(Map<String, dynamic> json) {
    return SalarySlipGrade(id: json['id'] ?? 0, name: json['name'] ?? '');
  }
}

class SalarySlipMaster {
  final int id;
  final SalarySlipGrade? grade;

  SalarySlipMaster({required this.id, this.grade});

  factory SalarySlipMaster.fromJson(Map<String, dynamic> json) {
    return SalarySlipMaster(
      id: json['id'] ?? 0,
      grade: json['grade'] != null
          ? SalarySlipGrade.fromJson(json['grade'])
          : null,
    );
  }
}

class SalarySlipAllowanceDetail {
  final int id;
  final String name;
  final bool isPercentage;

  SalarySlipAllowanceDetail({
    required this.id,
    required this.name,
    required this.isPercentage,
  });

  factory SalarySlipAllowanceDetail.fromJson(Map<String, dynamic> json) {
    return SalarySlipAllowanceDetail(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      isPercentage: json['isPercentage'] ?? false,
    );
  }
}

class SalarySlipAllowance {
  final int id;
  final double amount;
  final SalarySlipAllowanceDetail? allowance;

  SalarySlipAllowance({required this.id, required this.amount, this.allowance});

  factory SalarySlipAllowance.fromJson(Map<String, dynamic> json) {
    return SalarySlipAllowance(
      id: json['id'] ?? 0,
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      allowance: json['allowance'] != null
          ? SalarySlipAllowanceDetail.fromJson(json['allowance'])
          : null,
    );
  }
}

class SalarySlip {
  final int id;
  final int month;
  final int year;
  final double basic;
  final double totalAllowances;
  final double deductions;
  final double netPay;
  final SalarySlipMaster? salaryMaster;
  final List<SalarySlipAllowance>? allowances;
  final DateTime? createdAt;

  SalarySlip({
    required this.id,
    required this.month,
    required this.year,
    required this.basic,
    required this.totalAllowances,
    required this.deductions,
    required this.netPay,
    this.salaryMaster,
    this.allowances,
    this.createdAt,
  });

  // Helper getters for backward compatibility
  String get gradeName => salaryMaster?.grade?.name ?? '';

  factory SalarySlip.fromJson(Map<String, dynamic> json) {
    List<SalarySlipAllowance>? parsedAllowances;
    if (json['allowances'] != null && json['allowances'] is List) {
      parsedAllowances = (json['allowances'] as List)
          .map((a) => SalarySlipAllowance.fromJson(a))
          .toList();
    }

    return SalarySlip(
      id: json['id'] ?? 0,
      month: json['month'] ?? 0,
      year: json['year'] ?? 0,
      basic: double.tryParse(json['basic']?.toString() ?? '0') ?? 0,
      totalAllowances:
          double.tryParse(json['totalAllowances']?.toString() ?? '0') ?? 0,
      deductions: double.tryParse(json['deductions']?.toString() ?? '0') ?? 0,
      netPay: double.tryParse(json['netPay']?.toString() ?? '0') ?? 0,
      salaryMaster: json['salaryMaster'] != null
          ? SalarySlipMaster.fromJson(json['salaryMaster'])
          : null,
      allowances: parsedAllowances,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'])
          : null,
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
      'December',
    ];
    return months[month - 1];
  }
}
