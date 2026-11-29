import 'package:intl/intl.dart';
import 'package:news_app_clean_architecture/features/la_loba/domain/entities/game.dart';
import 'package:news_app_clean_architecture/features/la_loba/domain/services/game_timing.dart';

/// "Finalizó 22:40" on finished games, "Última mano 22:40" on open ones
/// (with the day when it differs from the start). Null before any hand.
String? gameEndLabel(GameEntity game) {
  final last = gameLastActivityAt(game);
  if (last == null) return null;

  final start = DateTime.fromMillisecondsSinceEpoch(game.date);
  final sameDay = start.year == last.year &&
      start.month == last.month &&
      start.day == last.day;
  final time = DateFormat(sameDay ? 'HH:mm' : 'dd/MM HH:mm').format(last);
  final prefix = game.status == 'finished' ? 'Finalizó' : 'Última mano';
  return '$prefix $time';
}

/// "Duración: 1 h 05 min", up to the last hand. Null before any hand.
String? gameDurationLabel(GameEntity game) {
  final duration = gameDuration(game);
  if (duration == null) return null;
  return 'Duración: ${formatGameDuration(duration)}';
}
