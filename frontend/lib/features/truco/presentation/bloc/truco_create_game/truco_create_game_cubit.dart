import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/truco/domain/entities/truco_game.dart';
import 'package:news_app_clean_architecture/features/truco/domain/entities/truco_team.dart';
import 'package:news_app_clean_architecture/features/truco/domain/repository/truco_game_repository.dart';
import 'package:news_app_clean_architecture/features/truco/presentation/bloc/truco_create_game/truco_create_game_state.dart';

/// Suggested name for a new game, e.g. "Truco 28/10".
String trucoSuggestedGameName(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${TrucoGame.defaultName} ${two(date.day)}/${two(date.month)}';
}

/// Form state of the "new Truco game" screen: name, mode, target, team
/// names, the seated players of each team and who deals first.
class TrucoCreateGameCubit extends Cubit<TrucoCreateGameState> {
  final TrucoGameRepository _repository;

  TrucoCreateGameCubit(this._repository, {DateTime Function()? now})
      : super(TrucoCreateGameState(
          name: trucoSuggestedGameName((now ?? DateTime.now)()),
        ));

  void rename(String name) {
    emit(state.copyWith(
      status: TrucoCreateGameStatus.editing,
      name: name,
      clearError: true,
    ));
  }

  /// Picks who deals the first hand; ignored for players not seated.
  void selectFirstDealer(String playerId) {
    if (!state.seatingOrder.contains(playerId)) return;
    emit(state.copyWith(
      status: TrucoCreateGameStatus.editing,
      preferredDealerId: playerId,
      clearError: true,
    ));
  }

  /// Loads a finished game's setup to play it again: same name, mode,
  /// target, teams and seats. The deck goes to whoever would deal next.
  void applyPreset(TrucoGame game) {
    final size = game.mode.playersPerTeam;
    List<String?> slots(TrucoTeam team) => [
          for (var i = 0; i < size; i++)
            i < team.playerIds.length ? team.playerIds[i] : null,
        ];
    emit(state.copyWith(
      status: TrucoCreateGameStatus.editing,
      name: game.name,
      mode: game.mode,
      targetScore: game.targetScore,
      teamA: game.teamA,
      teamB: game.teamB,
      slotsA: slots(game.teamA),
      slotsB: slots(game.teamB),
      preferredDealerId: game.currentDealerId,
      clearError: true,
    ));
  }

  void selectMode(TrucoMode mode) {
    final size = mode.playersPerTeam;
    List<String?> resize(TrucoTeamSide side) {
      final current = state.slotsOf(side);
      return [
        for (var i = 0; i < size; i++) i < current.length ? current[i] : null,
      ];
    }

    _emitSlots(resize(TrucoTeamSide.a), resize(TrucoTeamSide.b), mode: mode);
  }

  /// Seats [playerId] in slot [index] of [side] (null empties the seat). A
  /// player already seated elsewhere moves here.
  void assignSlot(TrucoTeamSide side, int index, String? playerId) {
    final slotsA = state.slotsOf(TrucoTeamSide.a);
    final slotsB = state.slotsOf(TrucoTeamSide.b);
    final target = side == TrucoTeamSide.a ? slotsA : slotsB;
    if (index < 0 || index >= target.length) return;

    if (playerId != null) {
      for (final slots in [slotsA, slotsB]) {
        for (var i = 0; i < slots.length; i++) {
          if (slots[i] == playerId) slots[i] = null;
        }
      }
    }
    target[index] = playerId;
    _emitSlots(slotsA, slotsB);
  }

  /// Moves a seat within its team (drag and drop), keeping empty seats.
  void reorderSlot(TrucoTeamSide side, int oldIndex, int newIndex) {
    final slots = state.slotsOf(side);
    if (oldIndex < 0 || oldIndex >= slots.length) return;
    final moved = slots.removeAt(oldIndex);
    slots.insert(newIndex.clamp(0, slots.length), moved);
    side == TrucoTeamSide.a
        ? _emitSlots(slots, state.slotsOf(TrucoTeamSide.b))
        : _emitSlots(state.slotsOf(TrucoTeamSide.a), slots);
  }

  void _emitSlots(
    List<String?> slotsA,
    List<String?> slotsB, {
    TrucoMode? mode,
  }) {
    List<String> seated(List<String?> slots) => [
          for (final id in slots)
            if (id != null) id
        ];
    emit(state.copyWith(
      status: TrucoCreateGameStatus.editing,
      mode: mode,
      slotsA: slotsA,
      slotsB: slotsB,
      teamA: state.teamA.copyWith(playerIds: seated(slotsA)),
      teamB: state.teamB.copyWith(playerIds: seated(slotsB)),
      clearError: true,
    ));
  }

  void selectTarget(int targetScore) {
    if (!trucoTargetScores.contains(targetScore)) return;
    emit(_editing(targetScore: targetScore));
  }

  void renameTeam(TrucoTeamSide side, String name) {
    emit(_withTeam(side, state.teamOf(side).copyWith(name: name)));
  }

  /// Adds the player to [side] (moving them out of the other team) or
  /// removes them if they already sit there. Ignored when the team is full.
  void togglePlayer(TrucoTeamSide side, String playerId) {
    final slots = state.slotsOf(side);
    final seatedAt = slots.indexOf(playerId);
    if (seatedAt >= 0) {
      assignSlot(side, seatedAt, null);
      return;
    }
    final free = slots.indexOf(null);
    if (free < 0) return;
    assignSlot(side, free, playerId);
  }

  /// Reorders a team so its seats match how the players actually sit.
  void movePlayer(TrucoTeamSide side, int oldIndex, int newIndex) =>
      reorderSlot(side, oldIndex, newIndex);

  Future<void> submit() async {
    final error = state.validationError;
    if (error != null) {
      emit(state.copyWith(status: TrucoCreateGameStatus.error, error: error));
      return;
    }
    if (state.status == TrucoCreateGameStatus.submitting) return;

    emit(state.copyWith(
      status: TrucoCreateGameStatus.submitting,
      clearError: true,
    ));
    final result = await _repository.createGame(
      name: state.name.trim(),
      mode: state.mode,
      targetScore: state.targetScore,
      teamA: state.teamA.copyWith(name: state.teamA.name.trim()),
      teamB: state.teamB.copyWith(name: state.teamB.name.trim()),
      seatingOrder: state.seatingOrder,
      // Validated above: a complete table always has a dealer.
      firstDealerId: state.firstDealerId!,
    );
    if (result is DataSuccess) {
      emit(state.copyWith(
        status: TrucoCreateGameStatus.created,
        createdGame: result.data,
      ));
    } else {
      emit(state.copyWith(
        status: TrucoCreateGameStatus.error,
        error: 'No se pudo crear la partida: ${result.error}',
      ));
    }
  }

  TrucoCreateGameState _withTeam(TrucoTeamSide side, TrucoTeam team) {
    return side == TrucoTeamSide.a
        ? _editing(teamA: team)
        : _editing(teamB: team);
  }

  TrucoCreateGameState _editing({
    TrucoMode? mode,
    int? targetScore,
    TrucoTeam? teamA,
    TrucoTeam? teamB,
  }) {
    return state.copyWith(
      status: TrucoCreateGameStatus.editing,
      mode: mode,
      targetScore: targetScore,
      teamA: teamA,
      teamB: teamB,
      clearError: true,
    );
  }
}
