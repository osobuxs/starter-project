import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:news_app_clean_architecture/features/la_loba/domain/entities/game.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/utils/game_time_labels.dart';

class GameHistoryTile extends StatelessWidget {
  final GameEntity game;
  final VoidCallback onTap;
  final bool showWinner;

  /// Shown under the date on finished games.
  final String? winnerName;

  /// Marks the game as won by the profile being viewed.
  final bool highlightWin;

  const GameHistoryTile({
    super.key,
    required this.game,
    required this.onTap,
    this.showWinner = false,
    this.winnerName,
    this.highlightWin = false,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd/MM/yyyy HH:mm')
        .format(DateTime.fromMillisecondsSinceEpoch(game.date));

    final timeLabels = [
      if (gameEndLabel(game) != null) gameEndLabel(game)!,
      if (gameDurationLabel(game) != null) gameDurationLabel(game)!,
    ];

    final isFinished = game.status == 'finished';
    final isPaused = game.status == 'paused';
    final isPlaying = game.status == 'playing';

    Color statusColor = Colors.grey;
    String statusLabel = 'Desconocido';

    if (isFinished) {
      statusColor = Colors.blueGrey;
      statusLabel = 'Finalizada';
    } else if (isPaused) {
      statusColor = Colors.orange;
      statusLabel = 'Pausada';
    } else if (isPlaying) {
      statusColor = Colors.green;
      statusLabel = 'En juego';
    }

    final showWinnerName =
        showWinner && isFinished && game.winnerId != null && winnerName != null;

    return ListTile(
      tileColor: highlightWin ? Colors.amber.shade50 : null,
      leading: Icon(
        isFinished
            ? Icons.check_circle
            : (isPaused ? Icons.pause_circle : Icons.play_circle_filled),
        color: statusColor,
      ),
      title: Text(game.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            dateStr,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          if (timeLabels.isNotEmpty)
            Text(
              timeLabels.join(' · '),
              key: ValueKey('game-time-${game.id}'),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          if (showWinnerName) ...[
            const SizedBox(height: 4),
            Text(
              'Ganador: $winnerName',
              key: ValueKey('game-winner-${game.id}'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.amber.shade900,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'Participantes: ${game.participantIds.length}',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
      isThreeLine: true,
      trailing: highlightWin
          ? Column(
              key: ValueKey('game-won-${game.id}'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events, color: Colors.amber[700]),
                Text(
                  'Ganó',
                  style: TextStyle(
                    color: Colors.amber.shade900,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            )
          : showWinner && isFinished && game.winnerId != null
              ? Icon(
                  Icons.emoji_events,
                  color: Colors.amber[700],
                )
              : Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
      onTap: onTap,
    );
  }
}
