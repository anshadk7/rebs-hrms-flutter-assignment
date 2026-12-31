import '../dio_base_service.dart';
import '../model/attendance_model.dart';
import '../model/employee_model.dart';
import '../model/leave_model.dart';

class HrmsDataSource {
  HrmsDataSource(this._api);

  final DioBaseService _api;
  String scenario = 'success';

  Future<Employee> fetchEmployee() async {
    return Employee.fromJson(await _api.get('/employee/me'));
  }

  Future<List<AttendanceRecord>> fetchAttendance(String month) async {
    final json = await _api.get('/attendance', query: {'month': month});
    final records = json['records'] as List<dynamic>? ?? const [];
    return records
        .map(
          (item) => AttendanceRecord.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<Map<String, dynamic>> submitAttendance(AttendanceEvent event) {
    return _api.post('/attendance/events', event.toApiJson());
  }

  Future<LeaveBalance> fetchLeaveBalance() async {
    return LeaveBalance.fromJson(await _api.get('/leave/balance'));
  }

  Future<List<LeaveRequest>> fetchLeaveRequests() async {
    final json = await _api.get('/leave/requests');
    final requests = json['requests'] as List<dynamic>? ?? const [];
    return requests
        .map(
          (item) => LeaveRequest.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<LeaveRequest> submitLeave({
    required LeaveType type,
    required String startDate,
    required String endDate,
    required String reason,
  }) async {
    final json = await _api.post('/leave/requests', {
      'type': type.name,
      'startDate': startDate,
      'endDate': endDate,
      'reason': reason,
    });
    return LeaveRequest.fromJson(json);
  }

  Future<String> fetchScenario() async {
    final json = await _api.get('/mock/scenario');
    final value = json['scenario'];
    if (value is String && value.isNotEmpty) {
      scenario = value;
    }
    return scenario;
  }

  Future<void> setScenario(String scenario) async {
    await _api.post('/mock/scenario', {'scenario': scenario});
    this.scenario = scenario;
  }
}
