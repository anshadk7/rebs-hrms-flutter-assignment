part of 'leave_bloc.dart';

sealed class LeaveEvent extends Equatable {
  const LeaveEvent();

  @override
  List<Object?> get props => [];
}

class LeaveStarted extends LeaveEvent {
  const LeaveStarted();
}

class LeaveSubmitted extends LeaveEvent {
  const LeaveSubmitted({
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.reason,
  });

  final LeaveType type;
  final String startDate;
  final String endDate;
  final String reason;

  @override
  List<Object?> get props => [type, startDate, endDate, reason];
}
