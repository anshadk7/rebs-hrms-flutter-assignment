part of 'attendance_bloc.dart';

sealed class AttendanceEventInput extends Equatable {
  const AttendanceEventInput();

  @override
  List<Object?> get props => [];
}

class AttendanceCheckInPressed extends AttendanceEventInput {
  const AttendanceCheckInPressed();
}

class AttendanceCheckOutPressed extends AttendanceEventInput {
  const AttendanceCheckOutPressed();
}
