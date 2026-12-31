import 'package:uuid/uuid.dart';

import '../../core/exceptions/api_exceptions.dart';
import '../../data/data_source/hrms_datasource.dart';
import '../../data/model/attendance_model.dart';
import '../../data/model/employee_model.dart';
import '../../data/model/leave_model.dart';
import '../../offline/connectivity/connectivity_service.dart';
import '../../offline/database/app_database.dart';
import '../../offline/location/location_service.dart';
import '../../offline/rules/attendance_rules.dart';
import '../../offline/rules/leave_rules.dart';
import '../../offline/sync/sync_service.dart';
import '../../offline/time/company_clock.dart';

class WorkspaceSnapshot {
  const WorkspaceSnapshot({
    required this.employee,
    required this.balance,
    required this.records,
    required this.events,
    required this.leaveRequests,
    required this.fromCache,
    required this.online,
    required this.todayKey,
  });

  final Employee employee;
  final LeaveBalance balance;
  final List<AttendanceRecord> records;
  final List<AttendanceEvent> events;
  final List<LeaveRequest> leaveRequests;
  final bool fromCache;
  final bool online;
  final String todayKey;
}

class WorkspaceRepository {
  WorkspaceRepository({
    required HrmsDataSource dataSource,
    required AppDatabase database,
    required ConnectivityService connectivity,
    required SimulatedLocationService location,
    required SyncService syncService,
    required CompanyClock clock,
  })  : _dataSource = dataSource,
        _database = database,
        _connectivity = connectivity,
        _location = location,
        _syncService = syncService,
        _clock = clock;

  final HrmsDataSource _dataSource;
  final AppDatabase _database;
  final ConnectivityService _connectivity;
  final SimulatedLocationService _location;
  final SyncService _syncService;
  final CompanyClock _clock;
  final _uuid = const Uuid();

  CompanyClock get clock => _clock;

  Future<WorkspaceSnapshot> loadDashboard() async {
    final online = await _connectivity.isOnline;
    ApiException? networkError;
    if (online) {
      try {
        final employee = await _dataSource.fetchEmployee();
        final balance = await _dataSource.fetchLeaveBalance();
        final records = await _dataSource.fetchAttendance(_clock.monthKey());
        final leave = await _dataSource.fetchLeaveRequests();
        await _database.putCache('employee', employee.toJson());
        await _database.putCache('balance', balance.toJson());
        await _database.putCache(
          'attendance',
          records.map((record) => record.toJson()).toList(),
        );
        await _database.putCache(
          'leave',
          leave.map((request) => request.toJson()).toList(),
        );
        return WorkspaceSnapshot(
          employee: _withConfiguredOffice(employee),
          balance: balance,
          records: _mergeLocal(records, await _database.events()),
          events: await _database.events(),
          leaveRequests: leave,
          fromCache: false,
          online: true,
          todayKey: _clock.todayKey(),
        );
      } on ApiException catch (error) {
        networkError = error;
      } catch (_) {
        networkError = const ApiException(
          'The dashboard response could not be read.',
        );
      }
    }

    final employeeJson = await _database.getCache('employee');
    if (employeeJson == null) {
      throw ApiException(
        networkError?.message ??
            'No saved dashboard is available. Connect once to load employee data.',
      );
    }
    final recordsJson = (await _database.getCache('attendance') as List?) ?? [];
    final leaveJson = (await _database.getCache('leave') as List?) ?? [];
    final balanceJson =
        (await _database.getCache('balance') as Map?) ?? {'casual': 0, 'sick': 0};
    final events = await _database.events();
    final records = recordsJson
        .map((item) => AttendanceRecord.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();

    return WorkspaceSnapshot(
      employee: _withConfiguredOffice(
        Employee.fromJson(Map<String, dynamic>.from(employeeJson as Map)),
      ),
      balance: LeaveBalance.fromJson(Map<String, dynamic>.from(balanceJson)),
      records: _mergeLocal(records, events),
      events: events,
      leaveRequests: leaveJson
          .map((item) => LeaveRequest.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      fromCache: true,
      online: online,
      todayKey: _clock.todayKey(),
    );
  }

  Future<AttendanceEvent> markAttendance(AttendanceEventType type) async {
    final snapshot = await loadDashboard();
    final workDate = _clock.todayKey();
    AttendanceRecord? todayRecord;
    for (final record in snapshot.records) {
      if (record.date == workDate) {
        todayRecord = record;
        break;
      }
    }
    final ruleError = type == AttendanceEventType.checkIn
        ? AttendanceRules.validateCheckIn(
            events: snapshot.events,
            workDate: workDate,
            todayRecord: todayRecord,
          )
        : AttendanceRules.validateCheckOut(
            events: snapshot.events,
            workDate: workDate,
            todayRecord: todayRecord,
          );
    if (ruleError != null) {
      throw ApiException(ruleError);
    }

    final location = await _location.current();
    if (!location.isOk) {
      throw ApiException(locationMessage(location.failure!));
    }
    final radiusError = AttendanceRules.validateOfficeRadius(
      office: snapshot.employee.office,
      latitude: location.latitude!,
      longitude: location.longitude!,
    );
    if (radiusError != null) {
      throw ApiException(radiusError);
    }

    final event = AttendanceEvent(
      eventId: _uuid.v4(),
      type: type,
      timestamp: _clock.now(),
      latitude: location.latitude!,
      longitude: location.longitude!,
      workDate: workDate,
      syncStatus: SyncStatus.pending,
      message: 'Saved on this device',
    );
    await _database.upsertEvent(event);

    if (await _connectivity.isOnline) {
      await _syncService.syncPending();
    }
    final saved = (await _database.events())
        .firstWhere((item) => item.eventId == event.eventId);
    return saved;
  }

  Future<SyncResult> syncNow() => _syncService.syncPending();

  Future<LeaveRequest> submitLeave({
    required LeaveType type,
    required String startDate,
    required String endDate,
    required String reason,
  }) async {
    if (!await _connectivity.isOnline) {
      throw const ApiException(
        'Leave submission needs connectivity. Previously loaded requests stay available offline.',
      );
    }
    final snapshot = await loadDashboard();
    final error = LeaveRules.validate(
      type: type,
      startDate: startDate,
      endDate: endDate,
      reason: reason,
      companyToday: _clock.todayKey(),
      balance: snapshot.balance,
      existing: snapshot.leaveRequests,
    );
    if (error != null) {
      throw ApiException(error);
    }
    final created = await _dataSource.submitLeave(
      type: type,
      startDate: startDate,
      endDate: endDate,
      reason: reason,
    );
    await loadDashboard();
    return created;
  }

  Employee _withConfiguredOffice(Employee employee) {
    return Employee(
      id: employee.id,
      name: employee.name,
      department: employee.department,
      timezone: employee.timezone,
      office: _location.configuredOffice(employee.office),
    );
  }

  List<AttendanceRecord> _mergeLocal(
    List<AttendanceRecord> records,
    List<AttendanceEvent> events,
  ) {
    final byDate = {for (final record in records) record.date: record};
    for (final event in events) {
      if (event.syncStatus == SyncStatus.rejected) continue;
      final current = byDate[event.workDate];
      if (event.type == AttendanceEventType.checkIn) {
        byDate[event.workDate] = AttendanceRecord(
          date: event.workDate,
          checkInAt: event.timestamp,
          checkOutAt: current?.checkOutAt,
          status: current?.checkOutAt == null ? 'checked_in' : 'checked_out',
        );
      } else {
        byDate[event.workDate] = AttendanceRecord(
          date: event.workDate,
          checkInAt: current?.checkInAt,
          checkOutAt: event.timestamp,
          status: 'checked_out',
        );
      }
    }
    final merged = byDate.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return merged;
  }
}
