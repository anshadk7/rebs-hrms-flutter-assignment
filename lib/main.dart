import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'app.dart';
import 'data/data_source/hrms_datasource.dart';
import 'data/dio_base_service.dart';
import 'data/repository/workspace_repository.dart';
import 'offline/connectivity/connectivity_service.dart';
import 'offline/database/app_database.dart';
import 'offline/location/location_service.dart';
import 'offline/sync/sync_service.dart';
import 'offline/time/company_clock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();

  final database = await AppDatabase.open();
  final api = DioBaseService();
  final dataSource = HrmsDataSource(api);
  final connectivity = ConnectivityService();
  final location = SimulatedLocationService(DeviceLocationService());
  final savedLat = double.tryParse(await database.getSetting('office_latitude') ?? '');
  final savedLng =
      double.tryParse(await database.getSetting('office_longitude') ?? '');
  if (savedLat != null && savedLng != null) {
    location.setOffice(latitude: savedLat, longitude: savedLng);
  }
  final syncService = SyncService(
    database: database,
    dataSource: dataSource,
    connectivity: connectivity,
  );
  final repository = WorkspaceRepository(
    dataSource: dataSource,
    database: database,
    connectivity: connectivity,
    location: location,
    syncService: syncService,
    clock: CompanyClock(),
  );

  runApp(
    RebsApp(
      repository: repository,
      location: location,
      dataSource: dataSource,
      connectivity: connectivity,
      database: database,
    ),
  );
}
