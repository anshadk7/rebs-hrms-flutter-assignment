part of 'leave_bloc.dart';

enum LeaveStatusView { loading, ready, failure }

class LeaveState extends Equatable {
  const LeaveState._({
    required this.status,
    this.requests = const [],
    this.balance,
    this.online = true,
    this.submitting = false,
    this.submitSucceeded = false,
    this.message,
  });

  const LeaveState.loading() : this._(status: LeaveStatusView.loading);

  const LeaveState.ready({
    required List<LeaveRequest> requests,
    required LeaveBalance balance,
    required bool online,
    String? message,
    bool submitSucceeded = false,
  }) : this._(
          status: LeaveStatusView.ready,
          requests: requests,
          balance: balance,
          online: online,
          submitSucceeded: submitSucceeded,
          message: message,
        );

  const LeaveState.failure(String message)
      : this._(status: LeaveStatusView.failure, message: message);

  final LeaveStatusView status;
  final List<LeaveRequest> requests;
  final LeaveBalance? balance;
  final bool online;
  final bool submitting;
  final bool submitSucceeded;
  final String? message;

  LeaveState copyWith({
    bool? submitting,
    bool? submitSucceeded,
    String? message,
    bool clearMessage = false,
  }) {
    return LeaveState._(
      status: status,
      requests: requests,
      balance: balance,
      online: online,
      submitting: submitting ?? this.submitting,
      submitSucceeded: submitSucceeded ?? this.submitSucceeded,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [
        status,
        requests,
        balance,
        online,
        submitting,
        submitSucceeded,
        message,
      ];
}
