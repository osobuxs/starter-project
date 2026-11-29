import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

/// Reads scores aloud. Abstract so the board can be tested without the
/// platform text-to-speech engine.
abstract class ScoreSpeaker {
  Future<void> speak(String text);

  void dispose();
}

/// One line per participant, e.g. "Juan, 45 puntos" or
/// "Ana, ganador, 80 puntos".
String scoreAnnouncement({
  required String name,
  required int score,
  bool eliminated = false,
  bool winner = false,
}) {
  final points = score == 1 || score == -1 ? 'punto' : 'puntos';
  final status = winner ? ', ganador' : (eliminated ? ', eliminado' : '');
  return '$name$status, $score $points';
}

/// Every participant in table order, one sentence each.
String scoreboardAnnouncement(List<String> lines) => lines.join('. ');

/// Said after the applause when a game ends.
String winnerAnnouncement(String winnerName) =>
    '¡Felicidades ganador, $winnerName!';

/// Uses the phone's native text-to-speech engine, in Spanish.
class TtsScoreSpeaker implements ScoreSpeaker {
  final FlutterTts _tts = FlutterTts();
  Future<void>? _initFuture;

  Future<void> _init() async {
    try {
      await _tts.awaitSpeakCompletion(false);
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      for (final locale in const ['es-AR', 'es-ES', 'es-US', 'es-MX']) {
        try {
          await _tts.setLanguage(locale);
          return;
        } catch (_) {
          // Try the next locale.
        }
      }
    } catch (_) {
      // Speech is an extra: never break the board.
    }
  }

  @override
  Future<void> speak(String text) async {
    await (_initFuture ??= _init());
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      // Speech is an extra: never break the board.
    }
  }

  @override
  void dispose() {
    if (_initFuture == null) return;
    unawaited(_tts.stop().catchError((Object _) => null));
  }
}
