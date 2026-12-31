import 'package:flutter_test/flutter_test.dart';
import 'package:rebs_hrms/data/model/leave_model.dart';
import 'package:rebs_hrms/offline/rules/leave_rules.dart';

void main() {
  test('overlapping leave dates are rejected', () {
    final error = LeaveRules.validate(
      type: LeaveType.casual,
      startDate: '2026-12-30',
      endDate: '2026-12-31',
      reason: 'Family visit planned',
      companyToday: '2026-12-30',
      balance: const LeaveBalance(casual: 8, sick: 6),
      existing: const [
        LeaveRequest(
          id: 'LV-1',
          type: LeaveType.casual,
          startDate: '2026-12-31',
          endDate: '2027-01-02',
          reason: 'Already planned leave',
          days: 3,
          status: LeaveStatus.pending,
        ),
      ],
    );
    expect(error, 'These dates overlap an existing pending or approved request.');
  });
}
