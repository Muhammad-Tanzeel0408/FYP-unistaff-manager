class SalaryDeduction {
  final int id;
  final int? salaryStructureId;
  final String type; // Tax, ProvidentFund, Other
  final String name;
  final double amount;
  final bool isPercentage;

  SalaryDeduction({
    required this.id,
    this.salaryStructureId,
    required this.type,
    required this.name,
    required this.amount,
    required this.isPercentage,
  });

  factory SalaryDeduction.fromJson(Map<String, dynamic> json) {
    return SalaryDeduction(
      id: json['id'] ?? 0,
      salaryStructureId: json['salaryStructureId'],
      type: json['type'] ?? 'Other',
      name: json['name'] ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      isPercentage: json['isPercentage'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'salaryStructureId': salaryStructureId,
      'type': type,
      'name': name,
      'amount': amount,
      'isPercentage': isPercentage,
    };
  }

  SalaryDeduction copyWith({
    int? id,
    int? salaryStructureId,
    String? type,
    String? name,
    double? amount,
    bool? isPercentage,
  }) {
    return SalaryDeduction(
      id: id ?? this.id,
      salaryStructureId: salaryStructureId ?? this.salaryStructureId,
      type: type ?? this.type,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      isPercentage: isPercentage ?? this.isPercentage,
    );
  }
}
