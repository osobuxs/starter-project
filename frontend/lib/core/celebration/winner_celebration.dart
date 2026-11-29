import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import 'score_speaker.dart';

/// Applause followed by "¡Felicidades ganador, [name]!" when a game ends.
/// Abstract so the finished page can be tested without audio plugins.
abstract class WinnerCelebration {
  Future<void> celebrate(String winnerName);

  void dispose();
}

class AudioWinnerCelebration implements WinnerCelebration {
  static const _applauseAsset = 'audio/la_loba/winner_applause.wav';

  /// Safety net in case the player never reports completion.
  static const _applauseTimeout = Duration(seconds: 6);

  final AudioPlayer _player = AudioPlayer();
  final ScoreSpeaker _speaker;

  AudioWinnerCelebration({ScoreSpeaker? speaker})
      : _speaker = speaker ?? TtsScoreSpeaker();

  @override
  Future<void> celebrate(String winnerName) async {
    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      final done = _player.onPlayerComplete.first;
      await _player.play(AssetSource(_applauseAsset));
      await done.timeout(_applauseTimeout, onTimeout: () {});
    } catch (_) {
      // Sound is an extra: still say the winner's name.
    }
    await _speaker.speak(winnerAnnouncement(winnerName));
  }

  @override
  void dispose() {
    _speaker.dispose();
    unawaited(_player.dispose().catchError((Object _) {}));
  }
}
