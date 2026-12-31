import 'package:flutter_test/flutter_test.dart';
import 'package:rebs_hrms/data/model/attendance_model.dart';
import 'package:rebs_hrms/offline/rules/attendance_rules.dart';

void main() {
  test('check-out without check-in is rejected', () {
    final error = AttendanceRules.validateCheckOut(
      events: const [],
      workDate: '2026-12-30',
    );
    expect(error, 'Check-out is allowed only after check-in.');
  });

  test('check-out is allowed when today already has a saved check-in', () {
    final error = AttendanceRules.validateCheckOut(
      events: const [],
      workDate: '2026-12-31',
      todayRecord: AttendanceRecord(
        date: '2026-12-31',
        checkInAt: DateTime.utc(2026, 12, 31, 4, 16),
        status: 'checked_in',
      ),
    );
    expect(error, isNull);
  });

  test('check-in is rejected when today already has a saved check-in', () {
    final error = AttendanceRules.validateCheckIn(
      events: const [],
      workDate: '2026-12-31',
      todayRecord: AttendanceRecord(
        date: '2026-12-31',
        checkInAt: DateTime.utc(2026, 12, 31, 4, 16),
        status: 'checked_in',
      ),
    );
    expect(error, 'You have already checked in today.');
  });

  test('a second check-in on the same day is rejected', () {
    final events = [
      AttendanceEvent(
        eventId: 'a',
        type: AttendanceEventType.checkIn,
        timestamp: DateTime(2026, 12, 30, 9),
        latitude: 12.97,
        longitude: 77.59,
        workDate: '2026-12-30',
        syncStatus: SyncStatus.pending,
      ),
    ];
    expect(
      AttendanceRules.validateCheckIn(events: events, workDate: '2026-12-30'),
      'You have already checked in today.',
    );
  });

  test('large office distances are shown in kilometers', () {
    expect(AttendanceRules.formatDistance(350), '350 m');
    expect(AttendanceRules.formatDistance(1500), '1.5 km');
    expect(AttendanceRules.formatDistance(354989), '355 km');
  });
}
