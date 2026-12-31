import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rebs_hrms/bloc/leave/leave_bloc.dart';
import 'package:rebs_hrms/data/model/leave_model.dart';
import 'package:rebs_hrms/screens/leave/leave_screen.dart';

class _MockLeaveBloc extends MockBloc<LeaveEvent, LeaveState>
    implements LeaveBloc {}

void main() {
  const balance = LeaveBalance(casual: 8, sick: 6);
  final ready = LeaveState.ready(
    requests: const [],
    balance: balance,
    online: true,
  );
  final submitted = LeaveState.ready(
    requests: const [
      LeaveRequest(
        id: 'LV-1003',
        type: LeaveType.casual,
        startDate: '2026-12-31',
        endDate: '2026-12-31',
        reason: 'Family visit planned',
        days: 1,
        status: LeaveStatus.pending,
      ),
    ],
    balance: const LeaveBalance(casual: 7, sick: 6),
    online: true,
    submitSucceeded: true,
    message: 'Leave request submitted.',
  );

  setUpAll(() {
    registerFallbackValue(
      const LeaveSubmitted(
        type: LeaveType.casual,
        startDate: '2026-12-31',
        endDate: '2026-12-31',
        reason: 'Family visit planned',
      ),
    );
  });

  testWidgets('leave form clears after a successful submit', (tester) async {
    final bloc = _MockLeaveBloc();
    final states = StreamController<LeaveState>.broadcast();
    addTearDown(states.close);
    when(() => bloc.state).thenReturn(ready);
    when(() => bloc.add(any())).thenReturn(null);
    whenListen(bloc, states.stream, initialState: ready);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<LeaveBloc>.value(
          value: bloc,
          child: const Scaffold(body: LeaveScreen()),
        ),
      ),
    );

    await tester.tap(find.text('Select date').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Select date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Family visit planned');
    await tester.tap(find.text('Submit leave'));
    await tester.pump();

    verify(() => bloc.add(any(that: isA<LeaveSubmitted>()))).called(1);

    when(() => bloc.state).thenReturn(submitted);
    states.add(submitted);
    await tester.pump();

    expect(find.text('Select date'), findsNWidgets(2));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    expect(find.text('Leave request submitted.'), findsOneWidget);
  });
}
