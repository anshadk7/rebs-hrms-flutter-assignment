part of 'dashboard_bloc.dart';

enum DashboardStatus { loading, ready, empty, failure }

class DashboardState extends Equatable {
  const DashboardState._({
    required this.status,
    this.snapshot,
    this.message,
  });

  const DashboardState.loading() : this._(status: DashboardStatus.loading);

  const DashboardState.ready(WorkspaceSnapshot snapshot)
      : this._(status: DashboardStatus.ready, snapshot: snapshot);

  const DashboardState.empty(WorkspaceSnapshot snapshot)
      : this._(status: DashboardStatus.empty, snapshot: snapshot);

  const DashboardState.failure(String message)
      : this._(status: DashboardStatus.failure, message: message);

  final DashboardStatus status;
  final WorkspaceSnapshot? snapshot;
  final String? message;

  @override
  List<Object?> get props => [status, snapshot, message];
}
