class SalaryDeduction {
  final int id;
  final String type; // Tax, ProvidentFund, Other
  final String name;
  final double amount;
  final bool isPercentage;

  SalaryDeduction({
    required this.id,
    required this.type,
    required this.name,
    required this.amount,
    required this.isPercentage,
  });

  factory SalaryDeduction.fromJson(Map<String, dynamic> json) {
    return SalaryDeduction(
      id: json['id'] ?? 0,
      type: json['type'] ?? 'Other',
      name: json['name'] ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      isPercentage: json['isPercentage'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'name': name,
      'amount': amount,
      'isPercentage': isPercentage,
    };
  }
}
