import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/truco/domain/entities/truco_game.dart';
import 'package:news_app_clean_architecture/features/truco/domain/repository/truco_game_repository.dart';
import 'package:news_app_clean_architecture/features/truco/presentation/bloc/truco_multi_game/truco_multi_game_event.dart';
import 'package:news_app_clean_architecture/features/truco/presentation/bloc/truco_multi_game/truco_multi_game_state.dart';

/// Fed by the realtime games subscription.
class _TrucoGamesUpdatedEvent extends TrucoMultiGameEvent {
  final List<TrucoGame> games;

  const _TrucoGamesUpdatedEvent(this.games);

  @override
  List<Object?> get props => [games];
}

/// Game list of the Iniciar tab. After the first load it follows Firestore
/// in real time, so a game finished elsewhere moves without a refresh.
class TrucoMultiGameBloc
    extends Bloc<TrucoMultiGameEvent, TrucoMultiGameState> {
  final TrucoGameRepository _repository;
  StreamSubscription<DataState<List<TrucoGame>>>? _subscription;

  TrucoMultiGameBloc(this._repository) : super(const TrucoMultiGameState()) {
    on<LoadTrucoGamesEvent>(_onLoad);
    on<_TrucoGamesUpdatedEvent>(
      (event, emit) => emit(_loaded(event.games)),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }

  TrucoMultiGameState _loaded(List<TrucoGame> games) {
    return state.copyWith(
      status: TrucoMultiGameStatus.loaded,
      playingGames: games.where((g) => !g.isFinished).toList(),
      finishedGames: games.where((g) => g.isFinished).toList(),
    );
  }

  Future<void> _onLoad(
    LoadTrucoGamesEvent event,
    Emitter<TrucoMultiGameState> emit,
  ) async {
    emit(state.copyWith(status: TrucoMultiGameStatus.loading));
    final result = await _repository.getGames();
    if (result is DataSuccess) {
      emit(_loaded(result.data ?? const []));
    } else {
      emit(state.copyWith(
        status: TrucoMultiGameStatus.error,
        error: result.error?.toString() ?? 'No se pudieron cargar las partidas',
      ));
    }

    // Stream errors are transient (offline): keep the last list.
    await _subscription?.cancel();
    _subscription = _repository.watchGames().listen((update) {
      if (update is DataSuccess<List<TrucoGame>> && !isClosed) {
        add(_TrucoGamesUpdatedEvent(update.data ?? const []));
      }
    });
  }
}
