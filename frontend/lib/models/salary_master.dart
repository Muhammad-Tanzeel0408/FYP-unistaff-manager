class SalaryMaster {
  final String id;
  final String grade;
  final double basic;
  final double allowances;
  final double deductions;
  final DateTime effectiveAt;
  final bool isActive;

  SalaryMaster({
    required this.id,
    required this.grade,
    required this.basic,
    required this.allowances,
    required this.deductions,
    required this.effectiveAt,
    required this.isActive,
  });

  factory SalaryMaster.fromJson(Map<String, dynamic> json) {
    return SalaryMaster(
      id: json['id']?.toString() ?? '',
      grade: json['grade'] ?? '',
      basic: (json['basic'] ?? 0).toDouble(),
      allowances: (json['allowances'] ?? 0).toDouble(),
      deductions: (json['deductions'] ?? 0).toDouble(),
      effectiveAt: DateTime.parse(json['effectiveAt']),
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'grade': grade,
      'basic': basic,
      'allowances': allowances,
      'deductions': deductions,
      'effectiveAt': effectiveAt.toIso8601String(),
      'isActive': isActive,
    };
  }
}

