import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rebs_hrms/data/data_source/hrms_datasource.dart';
import 'package:rebs_hrms/data/dio_base_service.dart';
import 'package:rebs_hrms/data/model/attendance_model.dart';
import 'package:rebs_hrms/offline/connectivity/connectivity_service.dart';
import 'package:rebs_hrms/offline/database/app_database.dart';
import 'package:rebs_hrms/offline/sync/sync_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Online extends ConnectivityService {
  @override
  Future<bool> get isOnline async => true;
}

class _RecordingApi extends HrmsDataSource {
  _RecordingApi() : super(DioBaseService(baseUrl: 'http://127.0.0.1:9'));

  final submitted = <String>[];

  @override
  Future<Map<String, dynamic>> submitAttendance(AttendanceEvent event) async {
    submitted.add('${event.type.name}:${event.eventId}');
    return {'eventId': event.eventId};
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('pending attendance survives restart and syncs in order', () async {
    final dir = await Directory.systemTemp.createTemp('rebs_hrms_');
    final path = p.join(dir.path, 'test.db');

    final first = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: path,
    );
    await first.upsertEvent(
      AttendanceEvent(
        eventId: 'in-1',
        type: AttendanceEventType.checkIn,
        timestamp: DateTime(2026, 12, 30, 9),
        latitude: 12.97,
        longitude: 77.59,
        workDate: '2026-12-30',
        syncStatus: SyncStatus.pending,
      ),
    );
    await first.upsertEvent(
      AttendanceEvent(
        eventId: 'out-1',
        type: AttendanceEventType.checkOut,
        timestamp: DateTime(2026, 12, 30, 18),
        latitude: 12.97,
        longitude: 77.59,
        workDate: '2026-12-30',
        syncStatus: SyncStatus.pending,
      ),
    );
    await first.close();

    final reopened = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: path,
    );
    final pending = await reopened.pendingEvents();
    expect(pending.map((event) => event.eventId), ['in-1', 'out-1']);

    final api = _RecordingApi();
    final sync = SyncService(
      database: reopened,
      dataSource: api,
      connectivity: _Online(),
    );
    final result = await sync.syncPending();
    expect(result.synced, 2);
    expect(api.submitted, ['checkIn:in-1', 'checkOut:out-1']);

    final again = await sync.syncPending();
    expect(again.synced, 0);
    expect(api.submitted, ['checkIn:in-1', 'checkOut:out-1']);
    await reopened.close();
  });
}
