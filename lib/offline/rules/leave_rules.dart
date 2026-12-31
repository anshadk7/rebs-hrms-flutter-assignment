import '../../data/model/leave_model.dart';

class LeaveRules {
  static int inclusiveDays(String startDate, String endDate) {
    final start = DateTime.parse(startDate);
    final end = DateTime.parse(endDate);
    return end.difference(start).inDays + 1;
  }

  static String? validate({
    required LeaveType type,
    required String startDate,
    required String endDate,
    required String reason,
    required String companyToday,
    required LeaveBalance balance,
    required List<LeaveRequest> existing,
  }) {
    if (startDate.compareTo(companyToday) < 0) {
      return 'Start date cannot be before the current company date.';
    }
    if (endDate.compareTo(startDate) < 0) {
      return 'End date cannot be before the start date.';
    }
    if (reason.replaceAll(RegExp(r'\s'), '').length < 10) {
      return 'Reason must contain at least 10 non-whitespace characters.';
    }
    final days = inclusiveDays(startDate, endDate);
    if (days > balance.forType(type)) {
      return 'Requested days exceed the available ${type.name} leave balance.';
    }
    final overlaps = existing.any((request) {
      if (request.status == LeaveStatus.rejected) return false;
      return startDate.compareTo(request.endDate) <= 0 &&
          endDate.compareTo(request.startDate) >= 0;
    });
    if (overlaps) {
      return 'These dates overlap an existing pending or approved request.';
    }
    return null;
  }
}
