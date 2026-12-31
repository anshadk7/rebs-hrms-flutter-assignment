# REBS HRMS — Offline Employee Workspace

Flutter assignment app for viewing attendance, checking in and out, and applying for leave. The app stays usable offline and syncs attendance when connectivity returns.

This project was created with AI assistance. Every submitted behaviour should be explainable and modifiable by the author.

## Deliverables

Submit the following, excluding the demonstration video:

- **Source:** this Git repository, or a source archive of the project.
- **Installable debug APK:** build with the steps below.
- **Mock API and setup instructions:** `mock_api/` plus the setup section in this README.
- **README:** architecture, setup, assumptions, completed features, limitations, and time spent.

### AI disclosure

Cursor was used to help write and revise application code, the mock API, tests, and this README. The author must be able to explain and modify everything submitted.

## Setup

1. Start the mock API:

```bash
cd mock_api
dart pub get
dart run bin/server.dart
```

The server listens on port 8080.

2. Run the app:

```bash
flutter pub get
flutter run
```

The app uses `http://127.0.0.1:8080` by default. That address stays the same, so the Review tab does not need an IP field.

On a physical phone, reverse the mock API port before launching:

```bash
adb reverse tcp:8080 tcp:8080
flutter run
```

An Android emulator without that reverse needs:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

### Debug APK

Keep the mock API running, then build and install the debug APK:

```bash
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

On a physical phone, run `adb reverse tcp:8080 tcp:8080` after install so the APK can reach `http://127.0.0.1:8080`.

### Tests

```bash
flutter test
```

## Architecture

The folder layout follows the existing POS project:

- `lib/core` — theme, constants, shared widgets
- `lib/data` — models, HTTP data source, repository
- `lib/bloc` — BLoC state management
- `lib/offline` — SQLite cache, location, rules, sync
- `lib/screens` — dashboard, leave, reviewer settings

BLoC was chosen because attendance, dashboard, leave, and sync are separate event-driven flows with explicit loading, success, and failure states.

SQLite stores cached dashboard data and the attendance outbox. Each attendance event gets a client UUID. The mock server treats that id as an idempotency key, so a retry after a timeout does not create a second record.

The Flutter app uses Dio for HTTP. Widgets do not return hardcoded employee, attendance, or leave data.

## Assumptions

- One preconfigured employee is used. Login is out of scope.
- There is one attendance session per working day. Overnight shifts are not supported.
- Company time uses `Asia/Kolkata`.
- Default office location is `12.9716, 77.5946`, with a 200 m radius.
- All calendar days count as leave days. Weekends and holidays are not excluded.
- Leave submission requires connectivity. Previously loaded leave requests remain viewable offline.
- Device-side checks give faster feedback. A production server must still repeat the same attendance and leave checks.

## Reviewer simulation

Open the **Review** tab.

- Set the office latitude and longitude used by the 200 m attendance check.
- Simulate being at the office, outside 200 m, or location permission failures.
- Switch the mock API to slow, timeout, server error, duplicate attendance, or leave rejection.

Review can override the office coordinates and save them on the device.

To simulate offline mode, disable the device network or stop the mock API after the dashboard has loaded once.

## Server checks a production backend must repeat

The app checks location, duplicate taps, and leave rules for faster feedback. The server must still verify:

- The employee identity and that the event belongs to the current company day.
- One check-in and one check-out per day, with check-out after check-in.
- The submitted coordinates are inside the office radius.
- The event id has not already been accepted.
- Leave dates, balance, overlap, and reason rules.

## Completed

- Dashboard with loading, empty, error, and offline states
- Check-in and check-out with GPS and a 200 m office rule
- Handling for denied, permanently denied, and unavailable location
- Offline attendance queue, pending/synced/rejected labels, restart persistence, manual sync, and sync on reconnect
- Leave form, validation, request list, and offline viewing of previously loaded requests
- Mock API with repeatable failure scenarios
- Automated tests for attendance rules, leave overlap, pending-event persistence, and dashboard/leave widget states

## Limitations

- Background sync while the app is terminated is out of scope.
- Leave submission is online only.
- The mock API keeps data in memory and resets when the server restarts.
- A debug APK installed on a physical phone still needs the mock API and `adb reverse`, unless the APK is rebuilt with a reachable `API_BASE_URL`.

## Time spent

About 8 hours, covering the Flutter app, mock API, tests, device checks, and README.
