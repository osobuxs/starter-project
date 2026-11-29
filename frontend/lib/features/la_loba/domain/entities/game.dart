import 'package:equatable/equatable.dart';

import 'hand.dart';

class GameEntity extends Equatable {
  final String id;
  final String name;
  final String status; // 'playing', 'paused', 'finished'
  final int date;
  final List<String> participantIds; // Firestore references
  final String currentDealerId;
  final int currentHand;
  final Map<String, dynamic>
      participantStates; // {participantId: {score: int, status: 'active'/'eliminated'/'reinstarted'}}
  final String? winnerId;
  final List<HandEntity> hands;

  /// When a hand was last closed or corrected (epoch ms). Null on games
  /// written before it was persisted.
  final int? updatedAt;

  const GameEntity({
    required this.id,
    required this.name,
    this.status = 'playing',
    required this.date,
    this.participantIds = const [],
    required this.currentDealerId,
    this.currentHand = 0,
    this.participantStates = const {},
    this.winnerId,
    this.hands = const [],
    this.updatedAt,
  });

  GameEntity copyWith({
    String? id,
    String? name,
    String? status,
    int? date,
    List<String>? participantIds,
    String? currentDealerId,
    int? currentHand,
    Map<String, dynamic>? participantStates,
    String? winnerId,
    bool clearWinnerId = false,
    List<HandEntity>? hands,
    int? updatedAt,
  }) {
    return GameEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      status: status ?? this.status,
      date: date ?? this.date,
      participantIds: participantIds ?? this.participantIds,
      currentDealerId: currentDealerId ?? this.currentDealerId,
      currentHand: currentHand ?? this.currentHand,
      participantStates: participantStates ?? this.participantStates,
      winnerId: clearWinnerId ? null : (winnerId ?? this.winnerId),
      hands: hands ?? this.hands,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        status,
        date,
        participantIds,
        currentDealerId,
        currentHand,
        participantStates,
        winnerId,
        hands,
        updatedAt,
      ];
}
