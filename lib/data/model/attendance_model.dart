enum AttendanceEventType { checkIn, checkOut }

enum SyncStatus { pending, synced, rejected }

class AttendanceRecord {
  const AttendanceRecord({
    required this.date,
    this.checkInAt,
    this.checkOutAt,
    required this.status,
  });

  final String date;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final String status;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      date: json['date'] as String,
      checkInAt: _parse(json['checkInAt']),
      checkOutAt: _parse(json['checkOutAt']),
      status: json['status'] as String? ?? 'not_checked_in',
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'checkInAt': checkInAt?.toIso8601String(),
        'checkOutAt': checkOutAt?.toIso8601String(),
        'status': status,
      };

  static DateTime? _parse(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.parse(value);
  }
}

class AttendanceEvent {
  const AttendanceEvent({
    required this.eventId,
    required this.type,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    required this.workDate,
    required this.syncStatus,
    this.message,
  });

  final String eventId;
  final AttendanceEventType type;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final String workDate;
  final SyncStatus syncStatus;
  final String? message;

  AttendanceEvent copyWith({SyncStatus? syncStatus, String? message}) {
    return AttendanceEvent(
      eventId: eventId,
      type: type,
      timestamp: timestamp,
      latitude: latitude,
      longitude: longitude,
      workDate: workDate,
      syncStatus: syncStatus ?? this.syncStatus,
      message: message ?? this.message,
    );
  }

  Map<String, dynamic> toApiJson() => {
        'eventId': eventId,
        'type': type == AttendanceEventType.checkIn ? 'check_in' : 'check_out',
        'timestamp': timestamp.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
      };

  factory AttendanceEvent.fromMap(Map<String, Object?> map) {
    return AttendanceEvent(
      eventId: map['event_id']! as String,
      type: map['type'] == 'check_in'
          ? AttendanceEventType.checkIn
          : AttendanceEventType.checkOut,
      timestamp: DateTime.parse(map['timestamp']! as String),
      latitude: (map['latitude']! as num).toDouble(),
      longitude: (map['longitude']! as num).toDouble(),
      workDate: map['work_date']! as String,
      syncStatus: SyncStatus.values.byName(map['sync_status']! as String),
      message: map['message'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
        'event_id': eventId,
        'type': type == AttendanceEventType.checkIn ? 'check_in' : 'check_out',
        'timestamp': timestamp.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'work_date': workDate,
        'sync_status': syncStatus.name,
        'message': message,
      };
}
