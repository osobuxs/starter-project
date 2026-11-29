import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/features/la_loba/domain/entities/game.dart';
import 'package:news_app_clean_architecture/features/la_loba/domain/entities/hand.dart';
import 'package:news_app_clean_architecture/features/la_loba/domain/services/game_timing.dart';

const _minute = 60 * 1000;

GameEntity _game({int? updatedAt, List<int> handTimes = const []}) {
  return GameEntity(
    id: 'g1',
    name: 'Partida',
    date: 0,
    currentDealerId: 'p1',
    updatedAt: updatedAt,
    hands: [
      for (var i = 0; i < handTimes.length; i++)
        HandEntity(handNumber: i + 1, dealerId: 'p1', timestamp: handTimes[i]),
    ],
  );
}

void main() {
  test('no activity before the first hand', () {
    expect(gameLastActivityAt(_game()), isNull);
    expect(gameDuration(_game()), isNull);
  });

  test('uses the persisted updatedAt (last hand closed or corrected)', () {
    final game = _game(updatedAt: 90 * _minute, handTimes: [10 * _minute]);
    expect(gameDuration(game), const Duration(minutes: 90));
  });

  test('legacy games fall back to the newest hand timestamp', () {
    final game = _game(handTimes: [10 * _minute, 42 * _minute]);
    expect(gameDuration(game), const Duration(minutes: 42));
  });

  test('formats minutes and hours', () {
    expect(formatGameDuration(const Duration(minutes: 12)), '12 min');
    expect(formatGameDuration(const Duration(minutes: 65)), '1 h 05 min');
  });
}
