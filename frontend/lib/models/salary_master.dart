import 'grade.dart';

class SalaryMasterUser {
  final int id;
  final String name;

  SalaryMasterUser({required this.id, required this.name});

  factory SalaryMasterUser.fromJson(Map<String, dynamic> json) {
    return SalaryMasterUser(id: json['id'] ?? 0, name: json['name'] ?? '');
  }
}

class SalaryMaster {
  final int id;
  final int gradeId;
  final int? userId;
  final double basic;
  final DateTime effectiveAt;
  final bool isActive;
  final Grade? grade;
  final SalaryMasterUser? user;
  final List<SalaryAllowance>? allowances;

  SalaryMaster({
    required this.id,
    required this.gradeId,
    this.userId,
    required this.basic,
    required this.effectiveAt,
    required this.isActive,
    this.grade,
    this.user,
    this.allowances,
  });

  // Helper to get grade name for display
  String get gradeName => grade?.name ?? 'Grade $gradeId';

  // Helper to calculate total allowances
  double get totalAllowances {
    if (allowances == null || allowances!.isEmpty) return 0;
    return allowances!.fold(0.0, (sum, a) {
      if (a.isPercentage) {
        return sum + (basic * a.amount / 100);
      }
      return sum + a.amount;
    });
  }

  factory SalaryMaster.fromJson(Map<String, dynamic> json) {
    List<SalaryAllowance>? parsedAllowances;
    if (json['allowances'] != null && json['allowances'] is List) {
      parsedAllowances = (json['allowances'] as List)
          .map((a) => SalaryAllowance.fromJson(a as Map<String, dynamic>))
          .toList();
    }

    Grade? grade;
    if (json['grade'] != null) {
      grade = Grade.fromJson(json['grade'] as Map<String, dynamic>);
    }

    SalaryMasterUser? user;
    if (json['user'] != null) {
      user = SalaryMasterUser.fromJson(json['user'] as Map<String, dynamic>);
    }

    return SalaryMaster(
      id: json['id'] ?? 0,
      gradeId: json['gradeId'] ?? 0,
      userId: json['userId'],
      basic: double.tryParse(json['basic']?.toString() ?? '0') ?? 0,
      effectiveAt: DateTime.parse(json['effectiveAt']),
      isActive: json['isActive'] ?? true,
      grade: grade,
      user: user,
      allowances: parsedAllowances,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'gradeId': gradeId,
      'userId': userId,
      'basic': basic,
      'effectiveAt': effectiveAt.toIso8601String(),
      'isActive': isActive,
      'allowances': allowances?.map((a) => a.toJson()).toList(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SalaryMaster &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class SalaryAllowance {
  final int? id;
  final int? salaryStructureId;
  final String name;
  final double amount;
  final bool isPercentage;
  final DateTime? createdAt;

  SalaryAllowance({
    this.id,
    this.salaryStructureId,
    required this.name,
    required this.amount,
    required this.isPercentage,
    this.createdAt,
  });

  factory SalaryAllowance.fromJson(Map<String, dynamic> json) {
    return SalaryAllowance(
      id: json['id'],
      salaryStructureId: json['salaryStructureId'],
      name: json['name'] ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      isPercentage: json['isPercentage'] ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {'name': name, 'amount': amount, 'isPercentage': isPercentage};
  }
}
