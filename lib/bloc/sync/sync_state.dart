part of 'sync_bloc.dart';

class SyncState extends Equatable {
  const SyncState({this.syncing = false, this.message});

  final bool syncing;
  final String? message;

  SyncState copyWith({
    bool? syncing,
    String? message,
    bool clearMessage = false,
  }) {
    return SyncState(
      syncing: syncing ?? this.syncing,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [syncing, message];
}
