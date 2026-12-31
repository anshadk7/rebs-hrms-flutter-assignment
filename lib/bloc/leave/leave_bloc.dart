import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/exceptions/api_exceptions.dart';
import '../../data/model/leave_model.dart';
import '../../data/repository/workspace_repository.dart';

part 'leave_event.dart';
part 'leave_state.dart';

class LeaveBloc extends Bloc<LeaveEvent, LeaveState> {
  LeaveBloc(this._repository) : super(const LeaveState.loading()) {
    on<LeaveStarted>(_onStarted);
    on<LeaveSubmitted>(_onSubmitted);
  }

  final WorkspaceRepository _repository;

  Future<void> _onStarted(LeaveStarted event, Emitter<LeaveState> emit) async {
    emit(const LeaveState.loading());
    try {
      final snapshot = await _repository.loadDashboard();
      emit(LeaveState.ready(
        requests: snapshot.leaveRequests,
        balance: snapshot.balance,
        online: snapshot.online,
      ));
    } on ApiException catch (error) {
      emit(LeaveState.failure(error.message));
    }
  }

  Future<void> _onSubmitted(
    LeaveSubmitted event,
    Emitter<LeaveState> emit,
  ) async {
    final current = state;
    if (current.status != LeaveStatusView.ready || current.submitting) return;
    emit(current.copyWith(
      submitting: true,
      submitSucceeded: false,
      clearMessage: true,
    ));
    try {
      await _repository.submitLeave(
        type: event.type,
        startDate: event.startDate,
        endDate: event.endDate,
        reason: event.reason,
      );
      final snapshot = await _repository.loadDashboard();
      emit(LeaveState.ready(
        requests: snapshot.leaveRequests,
        balance: snapshot.balance,
        online: snapshot.online,
        submitSucceeded: true,
        message: 'Leave request submitted.',
      ));
    } on ApiException catch (error) {
      emit(current.copyWith(submitting: false, message: error.message));
    }
  }
}
