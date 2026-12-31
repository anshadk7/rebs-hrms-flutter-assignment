import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rebs_hrms/bloc/attendance/attendance_bloc.dart';
import 'package:rebs_hrms/bloc/dashboard/dashboard_bloc.dart';
import 'package:rebs_hrms/bloc/sync/sync_bloc.dart';
import 'package:rebs_hrms/data/model/attendance_model.dart';
import 'package:rebs_hrms/data/model/employee_model.dart';
import 'package:rebs_hrms/data/model/leave_model.dart';
import 'package:rebs_hrms/data/repository/workspace_repository.dart';
import 'package:rebs_hrms/screens/dashboard/dashboard_screen.dart';

class _MockDashboardBloc extends MockBloc<DashboardEvent, DashboardState>
    implements DashboardBloc {}

class _MockAttendanceBloc
    extends MockBloc<AttendanceEventInput, AttendanceUiState>
    implements AttendanceBloc {}

class _MockSyncBloc extends MockBloc<SyncEvent, SyncState> implements SyncBloc {}

void main() {
  testWidgets('dashboard shows a loading indicator', (tester) async {
    final bloc = _MockDashboardBloc();
    when(() => bloc.state).thenReturn(const DashboardState.loading());

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<DashboardBloc>.value(
          value: bloc,
          child: const Scaffold(body: DashboardScreen()),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('dashboard shows an error state', (tester) async {
    final bloc = _MockDashboardBloc();
    when(() => bloc.state).thenReturn(
      const DashboardState.failure('Unable to load the dashboard.'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<DashboardBloc>.value(
          value: bloc,
          child: const Scaffold(body: DashboardScreen()),
        ),
      ),
    );

    expect(find.text('Could not load dashboard'), findsOneWidget);
    expect(find.text('Unable to load the dashboard.'), findsOneWidget);
  });

  testWidgets('latest attendance shows 12-hour times with AM or PM', (
    tester,
  ) async {
    final dashboardBloc = _MockDashboardBloc();
    final attendanceBloc = _MockAttendanceBloc();
    final syncBloc = _MockSyncBloc();
    when(() => attendanceBloc.state).thenReturn(const AttendanceUiState());
    when(() => syncBloc.state).thenReturn(const SyncState());
    when(() => dashboardBloc.state).thenReturn(
      DashboardState.ready(
        WorkspaceSnapshot(
          employee: const Employee(
            id: 'EMP-1042',
            name: 'Asha Menon',
            department: 'Engineering',
            timezone: 'Asia/Kolkata',
            office: OfficeConfig(
              name: 'REBS Bengaluru Office',
              latitude: 12.9716,
              longitude: 77.5946,
              radiusMeters: 200,
            ),
          ),
          balance: const LeaveBalance(casual: 8, sick: 6),
          records: [
            AttendanceRecord(
              date: '2026-12-31',
              checkInAt: DateTime(2026, 12, 31, 9, 46),
              checkOutAt: DateTime(2026, 12, 31, 18, 1),
              status: 'checked_out',
            ),
          ],
          events: const [],
          leaveRequests: const [],
          fromCache: false,
          online: true,
          todayKey: '2026-12-31',
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider<DashboardBloc>.value(value: dashboardBloc),
            BlocProvider<AttendanceBloc>.value(value: attendanceBloc),
            BlocProvider<SyncBloc>.value(value: syncBloc),
          ],
          child: const Scaffold(body: DashboardScreen()),
        ),
      ),
    );

    expect(find.text('In 09:46 AM · Out 06:01 PM'), findsOneWidget);
    expect(find.text('Check-in: 09:46 AM'), findsOneWidget);
    expect(find.text('Check-out: 06:01 PM'), findsOneWidget);
  });
}
