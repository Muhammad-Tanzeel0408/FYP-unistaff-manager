class Leave {
  final String id;
  final String userId;
  final String? userName;
  final String type;
  final DateTime fromDate;
  final DateTime toDate;
  final String reason;
  final String status; // pending, approved, rejected
  final String? reviewComments;
  final DateTime? createdAt;

  Leave({
    required this.id,
    required this.userId,
    this.userName,
    required this.type,
    required this.fromDate,
    required this.toDate,
    required this.reason,
    required this.status,
    this.reviewComments,
    this.createdAt,
  });

  factory Leave.fromJson(Map<String, dynamic> json) {
    return Leave(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? json['user']?['id']?.toString() ?? '',
      userName: json['user']?['name'] ?? json['userName'],
      type: json['type'] ?? '',
      fromDate: DateTime.parse(json['fromDate']),
      toDate: DateTime.parse(json['toDate']),
      reason: json['reason'] ?? '',
      status: json['status'] ?? 'pending',
      reviewComments: json['reviewComments'],
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'fromDate': fromDate.toIso8601String(),
      'toDate': toDate.toIso8601String(),
      'reason': reason,
    };
  }

  int get days {
    return toDate.difference(fromDate).inDays + 1;
  }
}

