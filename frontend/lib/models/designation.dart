class Designation {
  final String id;
  final String name;
  final String? description;

  Designation({
    required this.id,
    required this.name,
    this.description,
  });

  factory Designation.fromJson(Map<String, dynamic> json) {
    return Designation(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      description: json['description'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
    };
  }
}

