import 'salary_deduction.dart';

class Allowance {
  final int id;
  final int? salaryStructureId;
  final String name;
  final double amount;
  final bool isPercentage;
  final DateTime? createdAt;

  Allowance({
    required this.id,
    this.salaryStructureId,
    required this.name,
    required this.amount,
    required this.isPercentage,
    this.createdAt,
  });

  factory Allowance.fromJson(Map<String, dynamic> json) {
    return Allowance(
      id: json['id'] ?? 0,
      salaryStructureId: json['salaryStructureId'],
      name: json['name'] ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      isPercentage: json['isPercentage'] ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'salaryStructureId': salaryStructureId,
      'name': name,
      'amount': amount,
      'isPercentage': isPercentage,
    };
  }

  Allowance copyWith({
    int? id,
    int? salaryStructureId,
    String? name,
    double? amount,
    bool? isPercentage,
    DateTime? createdAt,
  }) {
    return Allowance(
      id: id ?? this.id,
      salaryStructureId: salaryStructureId ?? this.salaryStructureId,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      isPercentage: isPercentage ?? this.isPercentage,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class GradeInfo {
  final int id;
  final String name;

  GradeInfo({required this.id, required this.name});

  factory GradeInfo.fromJson(Map<String, dynamic> json) {
    return GradeInfo(id: json['id'] ?? 0, name: json['name'] ?? '');
  }
}

class SalaryStructureInfo {
  final int id;
  final double basic;
  final GradeInfo? grade;
  final DateTime? effectiveAt;

  SalaryStructureInfo({
    required this.id,
    required this.basic,
    this.grade,
    this.effectiveAt,
  });

  factory SalaryStructureInfo.fromJson(Map<String, dynamic> json) {
    return SalaryStructureInfo(
      id: json['id'] ?? 0,
      basic: double.tryParse(json['basic']?.toString() ?? '0') ?? 0,
      grade: json['grade'] != null ? GradeInfo.fromJson(json['grade']) : null,
      effectiveAt: json['effectiveAt'] != null
          ? DateTime.parse(json['effectiveAt'])
          : null,
    );
  }

  int? get gradeId => grade?.id;
}

class UserAllowancesResponse {
  final int userId;
  final SalaryStructureInfo? salaryStructure;
  final List<Allowance> allowances;

  UserAllowancesResponse({
    required this.userId,
    this.salaryStructure,
    required this.allowances,
  });

  factory UserAllowancesResponse.fromJson(Map<String, dynamic> json) {
    return UserAllowancesResponse(
      userId: json['userId'] ?? 0,
      salaryStructure: json['salaryStructure'] != null
          ? SalaryStructureInfo.fromJson(json['salaryStructure'])
          : null,
      allowances:
          (json['allowances'] as List<dynamic>?)
              ?.map((e) => Allowance.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class UserDeductionsResponse {
  final int userId;
  final SalaryStructureInfo? salaryStructure;
  final List<SalaryDeduction> deductions;

  UserDeductionsResponse({
    required this.userId,
    this.salaryStructure,
    required this.deductions,
  });

  factory UserDeductionsResponse.fromJson(Map<String, dynamic> json) {
    return UserDeductionsResponse(
      userId: json['userId'] ?? 0,
      salaryStructure: json['salaryStructure'] != null
          ? SalaryStructureInfo.fromJson(json['salaryStructure'])
          : null,
      deductions:
          (json['deductions'] as List<dynamic>?)
              ?.map((e) => SalaryDeduction.fromJson(e))
              .toList() ??
          [],
    );
  }
}
