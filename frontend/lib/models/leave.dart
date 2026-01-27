class Leave {
  final String id;
  final String userId;
  final String? userName;
  final String leaveType;
  final DateTime fromDate;
  final DateTime toDate;
  final String reason;
  final String status; // Pending, Approved, Rejected
  final String? currentApprover;
  final bool isHalfDay;
  final String? reviewComments;
  final String? attachmentPath;
  final DateTime? createdAt;

  Leave({
    required this.id,
    required this.userId,
    this.userName,
    required this.leaveType,
    required this.fromDate,
    required this.toDate,
    required this.reason,
    required this.status,
    this.currentApprover,
    this.isHalfDay = false,
    this.reviewComments,
    this.attachmentPath,
    this.createdAt,
  });

  factory Leave.fromJson(Map<String, dynamic> json) {
    // Handle leaveType which can be a string or an object with name
    String leaveTypeName = '';
    if (json['leaveType'] != null) {
      if (json['leaveType'] is Map) {
        leaveTypeName = json['leaveType']['name']?.toString() ?? '';
      } else {
        leaveTypeName = json['leaveType'].toString();
      }
    } else if (json['type'] != null) {
      leaveTypeName = json['type'].toString();
    }

    return Leave(
      id: json['id']?.toString() ?? '',
      userId:
          json['userId']?.toString() ?? json['user']?['id']?.toString() ?? '',
      userName: json['user']?['name'] ?? json['userName'],
      leaveType: leaveTypeName,
      fromDate: DateTime.parse(json['fromDate']),
      toDate: DateTime.parse(json['toDate']),
      reason: json['reason'] ?? '',
      status: json['status'] ?? 'Pending',
      currentApprover: json['currentApprover'],
      isHalfDay: json['isHalfDay'] ?? false,
      reviewComments: json['reviewComments'],
      attachmentPath: json['attachmentPath'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : json['appliedAt'] != null
          ? DateTime.parse(json['appliedAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'leaveType': leaveType,
      'fromDate': fromDate.toIso8601String(),
      'toDate': toDate.toIso8601String(),
      'reason': reason,
      'isHalfDay': isHalfDay,
    };
  }

  int get days {
    if (isHalfDay) return -1;
    return toDate.difference(fromDate).inDays + 1;
  }

  double get totalDays {
    if (isHalfDay) return 0.5;
    return (toDate.difference(fromDate).inDays + 1).toDouble();
  }
}
