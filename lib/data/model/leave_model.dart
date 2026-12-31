enum LeaveType { casual, sick }

enum LeaveStatus { pending, approved, rejected }

class LeaveBalance {
  const LeaveBalance({required this.casual, required this.sick});

  final int casual;
  final int sick;

  int forType(LeaveType type) => type == LeaveType.casual ? casual : sick;

  factory LeaveBalance.fromJson(Map<String, dynamic> json) {
    return LeaveBalance(
      casual: (json['casual'] as num).toInt(),
      sick: (json['sick'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {'casual': casual, 'sick': sick};
}

class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.days,
    required this.status,
  });

  final String id;
  final LeaveType type;
  final String startDate;
  final String endDate;
  final String reason;
  final int days;
  final LeaveStatus status;

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      id: json['id'] as String,
      type: json['type'] == 'sick' ? LeaveType.sick : LeaveType.casual,
      startDate: json['startDate'] as String,
      endDate: json['endDate'] as String,
      reason: json['reason'] as String,
      days: (json['days'] as num).toInt(),
      status: LeaveStatus.values.byName(json['status'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'startDate': startDate,
        'endDate': endDate,
        'reason': reason,
        'days': days,
        'status': status.name,
      };
}
