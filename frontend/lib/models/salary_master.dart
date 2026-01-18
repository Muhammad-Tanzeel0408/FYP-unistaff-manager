class SalaryMaster {
  final String id;
  final String grade;
  final double basic;
  final double totalAllowances;
  final double deductions;
  final DateTime effectiveAt;
  final bool isActive;
  final List<SalaryAllowance>? allowances;

  SalaryMaster({
    required this.id,
    required this.grade,
    required this.basic,
    required this.totalAllowances,
    required this.deductions,
    required this.effectiveAt,
    required this.isActive,
    this.allowances,
  });

  factory SalaryMaster.fromJson(Map<String, dynamic> json) {
    return SalaryMaster(
      id: json['id']?.toString() ?? '',
      grade: json['grade'] ?? '',
      basic: double.parse(json['basic']?.toString() ?? '0'),
      totalAllowances: double.parse(json['totalAllowances']?.toString() ?? json['allowances']?.toString() ?? '0'),
      deductions: double.parse(json['deductions']?.toString() ?? '0'),
      effectiveAt: DateTime.parse(json['effectiveAt']),
      isActive: json['isActive'] ?? true,
      allowances: json['allowances'] != null && json['allowances'] is List
          ? (json['allowances'] as List).map((a) => SalaryAllowance.fromJson(a)).toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'grade': grade,
      'basic': basic,
      'totalAllowances': totalAllowances,
      'deductions': deductions,
      'effectiveAt': effectiveAt.toIso8601String(),
      'isActive': isActive,
      'allowances': allowances?.map((a) => a.toJson()).toList(),
    };
  }
}

class SalaryAllowance {
  final String name;
  final double amount;
  final bool isPercentage;

  SalaryAllowance({
    required this.name,
    required this.amount,
    required this.isPercentage,
  });

  factory SalaryAllowance.fromJson(Map<String, dynamic> json) {
    return SalaryAllowance(
      name: json['name'] ?? '',
      amount: double.parse(json['amount']?.toString() ?? '0'),
      isPercentage: json['isPercentage'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'amount': amount,
      'isPercentage': isPercentage,
    };
  }
}

