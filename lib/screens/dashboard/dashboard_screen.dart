import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../bloc/attendance/attendance_bloc.dart';
import '../../bloc/dashboard/dashboard_bloc.dart';
import '../../bloc/sync/sync_bloc.dart';
import '../../core/utils/global_widgets/state_view.dart';
import '../../core/utils/global_widgets/status_chip.dart';
import '../../data/model/attendance_model.dart';
import '../../data/repository/workspace_repository.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        if (state.status == DashboardStatus.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.status == DashboardStatus.failure) {
          return StateView(
            title: 'Could not load dashboard',
            message: state.message ?? 'Please try again.',
            icon: Icons.error_outline,
            actionLabel: 'Retry',
            onAction: () =>
                context.read<DashboardBloc>().add(const DashboardRefreshed()),
          );
        }

        final snapshot = state.snapshot!;
        return RefreshIndicator(
          onRefresh: () async {
            context.read<DashboardBloc>().add(const DashboardRefreshed());
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (!snapshot.online || snapshot.fromCache)
                const _Banner(
                  text:
                      'Offline. Showing saved data. Attendance can still be queued.',
                ),
              _EmployeeCard(snapshot: snapshot),
              const SizedBox(height: 12),
              _TodayCard(snapshot: snapshot),
              const SizedBox(height: 12),
              const _AttendanceActions(),
              const SizedBox(height: 12),
              _RecentAttendance(snapshot: snapshot),
              if (state.status == DashboardStatus.empty) ...[
                const SizedBox(height: 12),
                const StateView(
                  title: 'No attendance yet',
                  message: 'Check in to start today’s attendance.',
                  icon: Icons.event_available_outlined,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text),
    );
  }
}

class _EmployeeCard extends StatelessWidget {
  const _EmployeeCard({required this.snapshot});
  final WorkspaceSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final employee = snapshot.employee;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(employee.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('${employee.id} · ${employee.department}'),
            const SizedBox(height: 12),
            Text(
              'Leave balance: Casual ${snapshot.balance.casual} · Sick ${snapshot.balance.sick}',
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.snapshot});
  final WorkspaceSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    AttendanceRecord? record;
    for (final item in snapshot.records) {
      if (item.date == snapshot.todayKey) {
        record = item;
        break;
      }
    }
    final status = record == null
        ? 'Not Checked In'
        : record.checkOutAt != null
            ? 'Checked Out'
            : 'Checked In';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Today's attendance",
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                StatusChip(
                  label: status,
                  color: status == 'Not Checked In'
                      ? Colors.blueGrey
                      : status == 'Checked In'
                          ? Colors.teal
                          : Colors.indigo,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Check-in: ${_time(record?.checkInAt)}'),
            Text('Check-out: ${_time(record?.checkOutAt)}'),
            Text('Working duration: ${_duration(record)}'),
          ],
        ),
      ),
    );
  }

  String _time(DateTime? value) {
    if (value == null) return '—';
    return DateFormat('hh:mm a').format(value.toLocal());
  }

  String _duration(AttendanceRecord? record) {
    if (record?.checkInAt == null) return '—';
    final end = record!.checkOutAt ?? DateTime.now();
    final diff = end.difference(record.checkInAt!);
    return '${diff.inHours}h ${diff.inMinutes.remainder(60)}m';
  }
}

class _AttendanceActions extends StatelessWidget {
  const _AttendanceActions();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AttendanceBloc, AttendanceUiState>(
      listener: (context, state) {
        if (state.message != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.message!)));
          context.read<DashboardBloc>().add(const DashboardRefreshed());
        }
      },
      builder: (context, state) {
        return Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: state.submitting
                    ? null
                    : () => context
                        .read<AttendanceBloc>()
                        .add(const AttendanceCheckInPressed()),
                child: const Text('Check in'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: state.submitting
                    ? null
                    : () => context
                        .read<AttendanceBloc>()
                        .add(const AttendanceCheckOutPressed()),
                child: const Text('Check out'),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RecentAttendance extends StatelessWidget {
  const _RecentAttendance({required this.snapshot});
  final WorkspaceSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final recent = snapshot.records.take(5).toList();
    final unsynced = snapshot.events
        .where((event) => event.syncStatus != SyncStatus.synced)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Latest attendance',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                BlocBuilder<SyncBloc, SyncState>(
                  builder: (context, state) {
                    return TextButton(
                      onPressed: state.syncing
                          ? null
                          : () =>
                              context.read<SyncBloc>().add(const SyncRequested()),
                      child: Text(state.syncing ? 'Syncing…' : 'Sync Now'),
                    );
                  },
                ),
              ],
            ),
            BlocListener<SyncBloc, SyncState>(
              listener: (context, state) {
                if (state.message != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.message!)),
                  );
                  context.read<DashboardBloc>().add(const DashboardRefreshed());
                }
              },
              child: const SizedBox.shrink(),
            ),
            if (unsynced.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...unsynced.map(
                (event) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    event.type == AttendanceEventType.checkIn
                        ? 'Check-in'
                        : 'Check-out',
                  ),
                  subtitle: Text(event.message ?? event.workDate),
                  trailing: StatusChip(
                    label: event.syncStatus == SyncStatus.pending
                        ? 'Pending Sync'
                        : 'Rejected',
                    color: event.syncStatus == SyncStatus.pending
                        ? Colors.orange
                        : Colors.red,
                  ),
                ),
              ),
            ],
            if (recent.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('No attendance records yet.'),
              )
            else
              ...recent.map(
                (record) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(record.date),
                  subtitle: Text(
                    'In ${_short(record.checkInAt)} · Out ${_short(record.checkOutAt)}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _short(DateTime? value) {
    if (value == null) return '—';
    return DateFormat('hh:mm a').format(value.toLocal());
  }
}
