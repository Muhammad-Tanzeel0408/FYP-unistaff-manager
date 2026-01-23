class Allowance {
  final int id;
  final int salaryStructureId;
  final String name;
  final double amount;
  final bool isPercentage;
  final DateTime? createdAt;
  final SalaryStructureRef? salaryStructure;

  Allowance({
    required this.id,
    required this.salaryStructureId,
    required this.name,
    required this.amount,
    required this.isPercentage,
    this.createdAt,
    this.salaryStructure,
  });

  factory Allowance.fromJson(Map<String, dynamic> json) {
    return Allowance(
      id: json['id'] ?? 0,
      salaryStructureId: json['salaryStructureId'] ?? 0,
      name: json['name'] ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      isPercentage: json['isPercentage'] ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      salaryStructure: json['salaryStructure'] != null
          ? SalaryStructureRef.fromJson(json['salaryStructure'])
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
}

class GradeRef {
  final int id;
  final String name;

  GradeRef({required this.id, required this.name});

  factory GradeRef.fromJson(Map<String, dynamic> json) {
    return GradeRef(id: json['id'] ?? 0, name: json['name'] ?? '');
  }
}

class SalaryStructureRef {
  final int id;
  final int gradeId;
  final GradeRef? grade;

  SalaryStructureRef({required this.id, required this.gradeId, this.grade});

  // Helper to get grade name
  String get gradeName => grade?.name ?? 'Grade $gradeId';

  factory SalaryStructureRef.fromJson(Map<String, dynamic> json) {
    return SalaryStructureRef(
      id: json['id'] ?? 0,
      gradeId: json['gradeId'] ?? 0,
      grade: json['grade'] != null ? GradeRef.fromJson(json['grade']) : null,
    );
  }
}
