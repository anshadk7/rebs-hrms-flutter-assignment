import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repository/workspace_repository.dart';

part 'sync_event.dart';
part 'sync_state.dart';

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  SyncBloc(this._repository) : super(const SyncState()) {
    on<SyncRequested>(_onSync);
  }

  final WorkspaceRepository _repository;

  Future<void> _onSync(SyncRequested event, Emitter<SyncState> emit) async {
    if (state.syncing) return;
    emit(state.copyWith(syncing: true, clearMessage: true));
    final result = await _repository.syncNow();
    emit(
      state.copyWith(
        syncing: false,
        message: result.message ??
            'Synced ${result.synced}, rejected ${result.rejected}, pending ${result.stillPending}.',
      ),
    );
  }
}
