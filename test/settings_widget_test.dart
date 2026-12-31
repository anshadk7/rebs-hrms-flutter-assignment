import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:rebs_hrms/data/data_source/hrms_datasource.dart';
import 'package:rebs_hrms/data/dio_base_service.dart';
import 'package:rebs_hrms/offline/database/app_database.dart';
import 'package:rebs_hrms/offline/location/location_service.dart';
import 'package:rebs_hrms/screens/settings/settings_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeApi extends HrmsDataSource {
  _FakeApi() : super(DioBaseService(baseUrl: 'http://127.0.0.1:9'));

  @override
  Future<String> fetchScenario() async => scenario;

  @override
  Future<void> setScenario(String scenario) async {
    this.scenario = scenario;
  }
}

void main() {
  late Directory dir;
  late AppDatabase database;
  late _FakeApi dataSource;
  late SimulatedLocationService location;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('rebs_settings_');
    database = await AppDatabase.open(path: p.join(dir.path, 'test.db'));
    dataSource = _FakeApi();
    location = SimulatedLocationService(DeviceLocationService());
  });

  tearDown(() async {
    await database.close();
    await dir.delete(recursive: true);
  });

  Future<void> pumpReview(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsScreen(
            location: location,
            dataSource: dataSource,
            database: database,
          ),
        ),
      ),
    );
  }

  testWidgets('review restores the last mock API scenario', (tester) async {
    dataSource.scenario = 'timeout';

    await pumpReview(tester);
    await tester.pump();

    expect(find.text('Timeouts'), findsOneWidget);
    expect(find.text('Successful responses'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpReview(tester);
    await tester.pump();

    expect(find.text('Timeouts'), findsOneWidget);
    expect(find.text('Successful responses'), findsNothing);
  });
}
