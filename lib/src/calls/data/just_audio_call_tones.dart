import 'dart:async';
import 'dart:developer';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_tones.dart';

/// [CallTones] over `just_audio`. They play as part of the call: where its
/// speaker button says and at the call's volume. The phone's audio session
/// belongs to the call, so the player never touches it.
final class JustAudioCallTones implements CallTones {
  CallTone? _tone;
  AudioPlayer? _player;

  /// The steps run one after another: a tone stops before the next starts.
  Future<void> _steps = Future.value();

  @override
  void play(CallTone? tone) {
    if (tone == _tone) {
      return;
    }
    _tone = tone;
    _steps = _steps.then((_) => _switchTo(tone));
  }

  Future<void> _switchTo(CallTone? tone) async {
    try {
      final previous = _player;
      _player = null;
      await previous?.dispose();
      if (tone == null || tone != _tone) {
        return;
      }
      final player = _player = AudioPlayer(
        handleInterruptions: false,
        androidApplyAudioAttributes: false,
        handleAudioSessionActivation: false,
      );
      await player.setAndroidAudioAttributes(
        const AndroidAudioAttributes(
          contentType: AndroidAudioContentType.sonification,
          usage: AndroidAudioUsage.voiceCommunication,
        ),
      );
      await player.setLoopMode(LoopMode.one);
      await player.setAsset(_asset(tone), package: 'tinode_flutter_chat');
      if (tone == _tone) {
        // The future only completes once playback ends.
        unawaited(player.play().catchError(_log));
      }
    } on Object catch (e, stackTrace) {
      _log(e, stackTrace);
    }
  }

  static String _asset(CallTone tone) => switch (tone) {
    CallTone.trying => 'assets/sounds/call_trying.wav',
    CallTone.ringing => 'assets/sounds/call_ringing.wav',
  };

  static void _log(Object error, StackTrace stackTrace) => log(
    'Could not play the sound of a call',
    name: 'tinode_flutter_chat',
    error: error,
    stackTrace: stackTrace,
  );
}
