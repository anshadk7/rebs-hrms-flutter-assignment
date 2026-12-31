import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';

/// Repeatable mock scenarios. Change with POST /mock/scenario.
enum MockScenario {
  success,
  slow,
  timeout,
  error,
  duplicate,
  leaveReject,
}

class MockStore {
  MockScenario scenario = MockScenario.success;

  final employee = <String, dynamic>{
    'id': 'EMP-1042',
    'name': 'Asha Menon',
    'department': 'Engineering',
    'timezone': 'Asia/Kolkata',
    'office': {
      'name': 'REBS Bengaluru Office',
      'latitude': 12.9716,
      'longitude': 77.5946,
      'radiusMeters': 200,
    },
  };

  final eventsById = <String, Map<String, dynamic>>{};
  final attendance = <Map<String, dynamic>>[];
  final leaveRequests = <Map<String, dynamic>>[
    {
      'id': 'LV-1001',
      'type': 'casual',
      'startDate': '2026-12-10',
      'endDate': '2026-12-11',
      'reason': 'Family function out of town',
      'days': 2,
      'status': 'approved',
    },
    {
      'id': 'LV-1002',
      'type': 'sick',
      'startDate': '2026-12-18',
      'endDate': '2026-12-18',
      'reason': 'Fever and medical rest',
      'days': 1,
      'status': 'rejected',
    },
  ];

  int casualBalance = 8;
  int sickBalance = 6;
  int _leaveSeq = 1003;

  MockStore() {
    _seedHistory();
  }

  void _seedHistory() {
    // Previous working days so the dashboard has history on first launch.
    final seeds = [
      ('2026-12-24', '09:12', '18:04'),
      ('2026-12-25', '09:05', '17:48'),
      ('2026-12-28', '09:20', '18:10'),
      ('2026-12-29', '08:58', '18:01'),
    ];
    for (final seed in seeds) {
      attendance.add({
        'date': seed.$1,
        'checkInAt': '${seed.$1}T${seed.$2}:00+05:30',
        'checkOutAt': '${seed.$1}T${seed.$3}:00+05:30',
        'status': 'checked_out',
      });
    }
  }
}

final store = MockStore();

Response jsonResponse(Object body, {int status = 200}) {
  return Response(
    status,
    body: jsonEncode(body),
    headers: {'content-type': 'application/json'},
  );
}

Future<void> applyScenario() async {
  switch (store.scenario) {
    case MockScenario.slow:
      await Future<void>.delayed(const Duration(seconds: 3));
    case MockScenario.timeout:
      // The handler stores the write first, then waits past the client timeout.
      break;
    case MockScenario.error:
      throw const MockHttpException(500, 'Mock server error');
    case MockScenario.success:
    case MockScenario.duplicate:
    case MockScenario.leaveReject:
      break;
  }
}

class MockHttpException implements Exception {
  const MockHttpException(this.status, this.message);
  final int status;
  final String message;
}

Future<void> finishTimeout() async {
  if (store.scenario == MockScenario.timeout) {
    await Future<void>.delayed(const Duration(seconds: 20));
  }
}

Router buildRouter() {
  final router = Router();

  router.get('/health', (Request request) {
    return jsonResponse({'ok': true, 'scenario': store.scenario.name});
  });

  router.get('/mock/scenario', (Request request) {
    return jsonResponse({'scenario': store.scenario.name});
  });

  router.post('/mock/scenario', (Request request) async {
    final body = jsonDecode(await request.readAsString()) as Map<String, dynamic>;
    final name = body['scenario'] as String? ?? 'success';
    store.scenario = MockScenario.values.firstWhere(
      (value) => value.name == name,
      orElse: () => MockScenario.success,
    );
    return jsonResponse({'scenario': store.scenario.name});
  });

  router.post('/mock/reset', (Request request) {
    final fresh = MockStore();
    store.scenario = MockScenario.success;
    store.eventsById.clear();
    store.attendance
      ..clear()
      ..addAll(fresh.attendance);
    store.leaveRequests
      ..clear()
      ..addAll(fresh.leaveRequests);
    store.casualBalance = fresh.casualBalance;
    store.sickBalance = fresh.sickBalance;
    return jsonResponse({'ok': true});
  });

  router.get('/employee/me', (Request request) async {
    await applyScenario();
    final response = jsonResponse(store.employee);
    await finishTimeout();
    return response;
  });

  router.get('/attendance', (Request request) async {
    await applyScenario();
    final month = request.url.queryParameters['month'];
    final records = store.attendance.where((record) {
      if (month == null || month.isEmpty) return true;
      return (record['date'] as String).startsWith(month);
    }).toList()
      ..sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
    final response = jsonResponse({'records': records});
    await finishTimeout();
    return response;
  });

  router.post('/attendance/events', (Request request) async {
    final body =
        jsonDecode(await request.readAsString()) as Map<String, dynamic>;
    final eventId = body['eventId'] as String?;
    if (eventId == null || eventId.isEmpty) {
      return jsonResponse({'message': 'eventId is required'}, status: 400);
    }

    // Idempotent replay: the same event id returns the original result.
    final existing = store.eventsById[eventId];
    if (existing != null) {
      await applyScenario();
      final response = jsonResponse(existing);
      await finishTimeout();
      return response;
    }

    if (store.scenario == MockScenario.duplicate) {
      return jsonResponse(
        {'message': 'Attendance already exists for this day'},
        status: 409,
      );
    }

    await applyScenario();

    final type = body['type'] as String?;
    final timestamp = body['timestamp'] as String?;
    if (type != 'check_in' && type != 'check_out') {
      return jsonResponse({'message': 'type must be check_in or check_out'},
          status: 422);
    }
    if (timestamp == null) {
      return jsonResponse({'message': 'timestamp is required'}, status: 422);
    }

    final day = timestamp.substring(0, 10);
    Map<String, dynamic>? dayRecord;
    for (final record in store.attendance) {
      if (record['date'] == day) {
        dayRecord = record;
        break;
      }
    }

    if (type == 'check_in') {
      if (dayRecord != null) {
        return jsonResponse(
          {'message': 'Attendance already exists for this day'},
          status: 409,
        );
      }
      dayRecord = {
        'date': day,
        'checkInAt': timestamp,
        'checkOutAt': null,
        'status': 'checked_in',
      };
      store.attendance.add(dayRecord);
    } else {
      if (dayRecord == null || dayRecord['checkInAt'] == null) {
        return jsonResponse(
          {'message': 'Check-out requires an earlier check-in'},
          status: 422,
        );
      }
      if (dayRecord['checkOutAt'] != null) {
        return jsonResponse(
          {'message': 'Attendance already exists for this day'},
          status: 409,
        );
      }
      dayRecord['checkOutAt'] = timestamp;
      dayRecord['status'] = 'checked_out';
    }

    final saved = {
      'eventId': eventId,
      'type': type,
      'timestamp': timestamp,
      'record': dayRecord,
    };
    store.eventsById[eventId] = saved;
    final response = jsonResponse(saved, status: 201);
    await finishTimeout();
    return response;
  });

  router.get('/leave/balance', (Request request) async {
    await applyScenario();
    final response = jsonResponse({
      'casual': store.casualBalance,
      'sick': store.sickBalance,
    });
    await finishTimeout();
    return response;
  });

  router.get('/leave/requests', (Request request) async {
    await applyScenario();
    final response = jsonResponse({'requests': store.leaveRequests});
    await finishTimeout();
    return response;
  });

  router.post('/leave/requests', (Request request) async {
    final body =
        jsonDecode(await request.readAsString()) as Map<String, dynamic>;

    if (store.scenario == MockScenario.leaveReject) {
      return jsonResponse(
        {'message': 'Server rejected this leave request'},
        status: 422,
      );
    }

    await applyScenario();

    final type = body['type'] as String?;
    final start = body['startDate'] as String?;
    final end = body['endDate'] as String?;
    final reason = (body['reason'] as String?) ?? '';
    if (type != 'casual' && type != 'sick') {
      return jsonResponse({'message': 'Leave type must be casual or sick'},
          status: 422);
    }
    if (start == null || end == null) {
      return jsonResponse({'message': 'Start and end dates are required'},
          status: 422);
    }
    if (end.compareTo(start) < 0) {
      return jsonResponse({'message': 'End date cannot be before start date'},
          status: 422);
    }
    if (reason.replaceAll(RegExp(r'\s'), '').length < 10) {
      return jsonResponse(
        {'message': 'Reason must contain at least 10 non-whitespace characters'},
        status: 422,
      );
    }

    final days = DateTime.parse(end).difference(DateTime.parse(start)).inDays + 1;
    final balance = type == 'casual' ? store.casualBalance : store.sickBalance;
    if (days > balance) {
      return jsonResponse(
        {'message': 'Requested days exceed the available balance'},
        status: 422,
      );
    }

    final overlaps = store.leaveRequests.any((request) {
      final status = request['status'] as String;
      if (status != 'pending' && status != 'approved') return false;
      final existingStart = request['startDate'] as String;
      final existingEnd = request['endDate'] as String;
      return start.compareTo(existingEnd) <= 0 && end.compareTo(existingStart) >= 0;
    });
    if (overlaps) {
      return jsonResponse(
        {'message': 'Leave dates overlap an existing request'},
        status: 422,
      );
    }

    final created = {
      'id': 'LV-${store._leaveSeq++}',
      'type': type,
      'startDate': start,
      'endDate': end,
      'reason': reason,
      'days': days,
      'status': 'pending',
    };
    store.leaveRequests.insert(0, created);
    if (type == 'casual') {
      store.casualBalance -= days;
    } else {
      store.sickBalance -= days;
    }
    final response = jsonResponse(created, status: 201);
    await finishTimeout();
    return response;
  });

  return router;
}

Middleware errorMiddleware() {
  return (inner) {
    return (request) async {
      try {
        return await inner(request);
      } on MockHttpException catch (error) {
        return jsonResponse({'message': error.message}, status: error.status);
      } catch (error) {
        return jsonResponse({'message': error.toString()}, status: 500);
      }
    };
  };
}

Future<void> main(List<String> args) async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(errorMiddleware())
      .addHandler(buildRouter().call);

  final server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);
  stdout.writeln('REBS mock API listening on http://127.0.0.1:${server.port}');
  stdout.writeln('Phone app address after adb reverse: http://127.0.0.1:${server.port}');
  stdout.writeln('Android emulator base URL: http://10.0.2.2:${server.port}');
}
