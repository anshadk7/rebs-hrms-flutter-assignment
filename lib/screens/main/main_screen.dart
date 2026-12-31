import 'package:material_ui/material_ui.dart';

import '../dashboard/dashboard_screen.dart';
import '../leave/leave_screen.dart';
import '../settings/settings_screen.dart';
import '../../data/data_source/hrms_datasource.dart';
import '../../offline/database/app_database.dart';
import '../../offline/location/location_service.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.location,
    required this.dataSource,
    required this.database,
  });

  final SimulatedLocationService location;
  final HrmsDataSource dataSource;
  final AppDatabase database;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const DashboardScreen(),
      const LeaveScreen(),
      SettingsScreen(
        location: widget.location,
        dataSource: widget.dataSource,
        database: widget.database,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('REBS HRMS')),
      body: SafeArea(child: pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            label: 'Leave',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune),
            label: 'Review',
          ),
        ],
      ),
    );
  }
}
