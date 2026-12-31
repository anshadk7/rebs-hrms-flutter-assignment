import '../../core/exceptions/api_exceptions.dart';
import '../../data/data_source/hrms_datasource.dart';
import '../../data/model/attendance_model.dart';
import '../connectivity/connectivity_service.dart';
import '../database/app_database.dart';

class SyncResult {
  const SyncResult({
    required this.synced,
    required this.rejected,
    required this.stillPending,
    this.message,
  });

  final int synced;
  final int rejected;
  final int stillPending;
  final String? message;
}

class SyncService {
  SyncService({
    required AppDatabase database,
    required HrmsDataSource dataSource,
    required ConnectivityService connectivity,
  })  : _database = database,
        _dataSource = dataSource,
        _connectivity = connectivity;

  final AppDatabase _database;
  final HrmsDataSource _dataSource;
  final ConnectivityService _connectivity;

  bool _running = false;

  Future<SyncResult> syncPending() async {
    if (_running) {
      return const SyncResult(synced: 0, rejected: 0, stillPending: 0);
    }
    _running = true;
    try {
      if (!await _connectivity.isOnline) {
        final pending = await _database.pendingEvents();
        return SyncResult(
          synced: 0,
          rejected: 0,
          stillPending: pending.length,
          message: 'Still offline. Pending events were kept.',
        );
      }

      var synced = 0;
      var rejected = 0;
      final pending = await _database.pendingEvents();
      for (final event in pending) {
        try {
          await _dataSource.submitAttendance(event);
          await _database.upsertEvent(
            event.copyWith(syncStatus: SyncStatus.synced, message: 'Synced'),
          );
          synced++;
        } on ApiException catch (error) {
          if (error.isTimeout || error.statusCode == null) {
            // Unknown outcome. Keep the same event id and stop so order is preserved.
            await _database.upsertEvent(event.copyWith(message: error.message));
            break;
          }
          if (error.isConflict || error.statusCode == 422) {
            await _database.upsertEvent(
              event.copyWith(
                syncStatus: SyncStatus.rejected,
                message: error.message,
              ),
            );
            rejected++;
            continue;
          }
          await _database.upsertEvent(event.copyWith(message: error.message));
          break;
        }
      }

      final remaining = await _database.pendingEvents();
      return SyncResult(
        synced: synced,
        rejected: rejected,
        stillPending: remaining.length,
      );
    } finally {
      _running = false;
    }
  }
}
