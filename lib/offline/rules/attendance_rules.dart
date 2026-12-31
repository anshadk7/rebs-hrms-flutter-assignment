import 'dart:math';

import '../../data/model/attendance_model.dart';
import '../../data/model/employee_model.dart';

class AttendanceRules {
  static String? validateCheckIn({
    required List<AttendanceEvent> events,
    required String workDate,
  }) {
    final existing = events.where(
      (event) =>
          event.workDate == workDate &&
          event.type == AttendanceEventType.checkIn &&
          event.syncStatus != SyncStatus.rejected,
    );
    if (existing.isNotEmpty) {
      return 'You have already checked in today.';
    }
    return null;
  }

  static String? validateCheckOut({
    required List<AttendanceEvent> events,
    required String workDate,
  }) {
    final checkedIn = events.any(
      (event) =>
          event.workDate == workDate &&
          event.type == AttendanceEventType.checkIn &&
          event.syncStatus != SyncStatus.rejected,
    );
    if (!checkedIn) {
      return 'Check-out is allowed only after check-in.';
    }
    final checkedOut = events.any(
      (event) =>
          event.workDate == workDate &&
          event.type == AttendanceEventType.checkOut &&
          event.syncStatus != SyncStatus.rejected,
    );
    if (checkedOut) {
      return 'You have already checked out today.';
    }
    return null;
  }

  static double distanceMeters({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
  }) {
    const earthRadius = 6371000.0;
    final dLat = _rad(toLat - fromLat);
    final dLng = _rad(toLng - fromLng);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_rad(fromLat)) * cos(_rad(toLat)) * sin(dLng / 2) * sin(dLng / 2);
    return 2 * earthRadius * atan2(sqrt(a), sqrt(1 - a));
  }

  static String? validateOfficeRadius({
    required OfficeConfig office,
    required double latitude,
    required double longitude,
  }) {
    final distance = distanceMeters(
      fromLat: latitude,
      fromLng: longitude,
      toLat: office.latitude,
      toLng: office.longitude,
    );
    if (distance > office.radiusMeters) {
      return 'You are ${formatDistance(distance)} from ${office.name}. '
          'Attendance is allowed only within ${office.radiusMeters.round()} m.';
    }
    return null;
  }

  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    final kilometers = meters / 1000;
    final text = kilometers >= 10
        ? kilometers.round().toString()
        : kilometers.toStringAsFixed(1);
    return '$text km';
  }

  static double _rad(double degrees) => degrees * pi / 180;
}
