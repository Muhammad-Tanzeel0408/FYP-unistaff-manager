class Designation {
  final String id;
  final String name;
  final String? scale;
  final String? status;

  Designation({
    required this.id,
    required this.name,
    this.scale,
    this.status,
  });

  factory Designation.fromJson(Map<String, dynamic> json) {
    return Designation(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      scale: json['scale'],
      status: json['status'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'scale': scale,
      'status': status,
    };
  }
}

