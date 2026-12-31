part of 'attendance_bloc.dart';

class AttendanceUiState extends Equatable {
  const AttendanceUiState({
    this.submitting = false,
    this.message,
    this.lastEvent,
  });

  final bool submitting;
  final String? message;
  final AttendanceEvent? lastEvent;

  AttendanceUiState copyWith({
    bool? submitting,
    String? message,
    AttendanceEvent? lastEvent,
    bool clearMessage = false,
  }) {
    return AttendanceUiState(
      submitting: submitting ?? this.submitting,
      message: clearMessage ? null : message ?? this.message,
      lastEvent: lastEvent ?? this.lastEvent,
    );
  }

  @override
  List<Object?> get props => [submitting, message, lastEvent?.eventId];
}
