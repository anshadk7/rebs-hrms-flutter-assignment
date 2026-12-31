import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/exceptions/api_exceptions.dart';
import '../../data/repository/workspace_repository.dart';

part 'dashboard_event.dart';
part 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc(this._repository) : super(const DashboardState.loading()) {
    on<DashboardStarted>(_onLoad);
    on<DashboardRefreshed>(_onLoad);
  }

  final WorkspaceRepository _repository;

  Future<void> _onLoad(
    DashboardEvent event,
    Emitter<DashboardState> emit,
  ) async {
    emit(const DashboardState.loading());
    try {
      final snapshot = await _repository.loadDashboard();
      if (snapshot.records.isEmpty && snapshot.events.isEmpty) {
        emit(DashboardState.empty(snapshot));
      } else {
        emit(DashboardState.ready(snapshot));
      }
    } on ApiException catch (error) {
      emit(DashboardState.failure(error.message));
    } catch (_) {
      emit(const DashboardState.failure('Unable to load the dashboard.'));
    }
  }
}
