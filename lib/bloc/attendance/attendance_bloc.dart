import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/exceptions/api_exceptions.dart';
import '../../data/model/attendance_model.dart';
import '../../data/repository/workspace_repository.dart';

part 'attendance_event.dart';
part 'attendance_state.dart';

class AttendanceBloc extends Bloc<AttendanceEventInput, AttendanceUiState> {
  AttendanceBloc(this._repository) : super(const AttendanceUiState()) {
    on<AttendanceCheckInPressed>(_onCheckIn);
    on<AttendanceCheckOutPressed>(_onCheckOut);
  }

  final WorkspaceRepository _repository;

  Future<void> _onCheckIn(
    AttendanceCheckInPressed event,
    Emitter<AttendanceUiState> emit,
  ) {
    return _submit(AttendanceEventType.checkIn, emit);
  }

  Future<void> _onCheckOut(
    AttendanceCheckOutPressed event,
    Emitter<AttendanceUiState> emit,
  ) {
    return _submit(AttendanceEventType.checkOut, emit);
  }

  Future<void> _submit(
    AttendanceEventType type,
    Emitter<AttendanceUiState> emit,
  ) async {
    if (state.submitting) return;
    emit(state.copyWith(submitting: true, clearMessage: true));
    try {
      final saved = await _repository.markAttendance(type);
      emit(
        state.copyWith(
          submitting: false,
          message: saved.syncStatus == SyncStatus.pending
              ? 'Saved locally and waiting to sync.'
              : 'Attendance saved.',
          lastEvent: saved,
        ),
      );
    } on ApiException catch (error) {
      emit(state.copyWith(submitting: false, message: error.message));
    } catch (_) {
      emit(
        state.copyWith(
          submitting: false,
          message: 'Unable to save attendance.',
        ),
      );
    }
  }
}
