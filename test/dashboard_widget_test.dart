import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rebs_hrms/bloc/dashboard/dashboard_bloc.dart';
import 'package:rebs_hrms/screens/dashboard/dashboard_screen.dart';

class _MockDashboardBloc extends MockBloc<DashboardEvent, DashboardState>
    implements DashboardBloc {}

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
}
