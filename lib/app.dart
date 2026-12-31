import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'bloc/attendance/attendance_bloc.dart';
import 'bloc/dashboard/dashboard_bloc.dart';
import 'bloc/leave/leave_bloc.dart';
import 'bloc/sync/sync_bloc.dart';
import 'core/utils/constants/app_constants.dart';
import 'core/utils/theme/app_theme.dart';
import 'data/data_source/hrms_datasource.dart';
import 'data/repository/workspace_repository.dart';
import 'offline/connectivity/connectivity_service.dart';
import 'offline/database/app_database.dart';
import 'offline/location/location_service.dart';
import 'screens/main/main_screen.dart';

class RebsApp extends StatelessWidget {
  const RebsApp({
    super.key,
    required this.repository,
    required this.location,
    required this.dataSource,
    required this.connectivity,
    required this.database,
  });

  final WorkspaceRepository repository;
  final SimulatedLocationService location;
  final HrmsDataSource dataSource;
  final ConnectivityService connectivity;
  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => DashboardBloc(repository)..add(const DashboardStarted()),
        ),
        BlocProvider(create: (_) => AttendanceBloc(repository)),
        BlocProvider(
          create: (_) => LeaveBloc(repository)..add(const LeaveStarted()),
        ),
        BlocProvider(create: (_) => SyncBloc(repository)),
      ],
      child: _ConnectivitySync(
        connectivity: connectivity,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          title: AppConstants.appName,
          theme: AppTheme.light(),
          home: MainScreen(
            location: location,
            dataSource: dataSource,
            database: database,
          ),
        ),
      ),
    );
  }
}

class _ConnectivitySync extends StatefulWidget {
  const _ConnectivitySync({required this.connectivity, required this.child});

  final ConnectivityService connectivity;
  final Widget child;

  @override
  State<_ConnectivitySync> createState() => _ConnectivitySyncState();
}

class _ConnectivitySyncState extends State<_ConnectivitySync> {
  bool? _wasOnline;

  @override
  void initState() {
    super.initState();
    widget.connectivity.onStatusChanged.listen((online) {
      final cameBack = _wasOnline == false && online;
      _wasOnline = online;
      if (cameBack && mounted) {
        context.read<SyncBloc>().add(const SyncRequested());
        context.read<DashboardBloc>().add(const DashboardRefreshed());
      }
    });
    widget.connectivity.isOnline.then((online) => _wasOnline = online);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
