import 'package:news_app_clean_architecture/features/la_loba/domain/entities/game.dart';

/// When the game was last touched: the last hand closed or corrected.
///
/// Uses the persisted `updatedAt` and falls back to the newest hand
/// timestamp for games written before it existed. Null when no hand was
/// played yet.
DateTime? gameLastActivityAt(GameEntity game) {
  var latest = game.updatedAt;
  for (final hand in game.hands) {
    if (latest == null || hand.timestamp > latest) latest = hand.timestamp;
  }
  if (latest == null) return null;
  return DateTime.fromMillisecondsSinceEpoch(latest);
}

/// Time from the start of the game to its last activity. Open games stop
/// counting at their last hand, so an abandoned game does not keep growing.
Duration? gameDuration(GameEntity game) {
  final last = gameLastActivityAt(game);
  if (last == null) return null;
  final elapsed =
      last.difference(DateTime.fromMillisecondsSinceEpoch(game.date));
  return elapsed.isNegative ? Duration.zero : elapsed;
}

/// Short Spanish label, e.g. "1 h 05 min" or "12 min".
String formatGameDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours == 0) return '$minutes min';
  return '$hours h ${minutes.toString().padLeft(2, '0')} min';
}
