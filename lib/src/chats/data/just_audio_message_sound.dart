import 'dart:async';
import 'dart:developer';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:tinode_flutter_chat/src/chats/domain/message_sound.dart';

/// [MessageSound] over `just_audio`. It plays as a sound of the interface:
/// at that volume, silent when the phone is, and without asking for the
/// audio focus, so music goes on.
final class JustAudioMessageSound implements MessageSound {
  AudioPlayer? _player;
  var _disposed = false;

  /// The plays run one after another: the first one loads the file.
  Future<void> _steps = Future.value();

  @override
  void play() => _steps = _steps.then((_) => _play());

  Future<void> _play() async {
    if (_disposed) {
      return;
    }
    try {
      if (_player case final player?) {
        // It counts as playing after its end, until it is paused.
        await player.pause();
        await player.seek(Duration.zero);
      } else {
        await _load();
      }
      // The future only completes once playback ends.
      unawaited(_player?.play().catchError(_log));
    } on Object catch (e, stackTrace) {
      _log(e, stackTrace);
    }
  }

  /// Keeps the player only once it is ready, so that a failure is tried
  /// again with the next message.
  Future<void> _load() async {
    final player = AudioPlayer(
      handleInterruptions: false,
      androidApplyAudioAttributes: false,
      handleAudioSessionActivation: false,
    );
    try {
      await player.setAndroidAudioAttributes(
        const AndroidAudioAttributes(
          contentType: AndroidAudioContentType.sonification,
          usage: AndroidAudioUsage.assistanceSonification,
        ),
      );
      await player.setAsset(
        'assets/sounds/message_received.wav',
        package: 'tinode_flutter_chat',
      );
    } on Object {
      unawaited(player.dispose().catchError(_log));
      rethrow;
    }
    _player = player;
  }

  @override
  void dispose() {
    _disposed = true;
    _steps = _steps.then((_) async {
      try {
        await _player?.dispose();
      } on Object catch (e, stackTrace) {
        _log(e, stackTrace);
      }
    });
  }

  static void _log(Object error, StackTrace stackTrace) => log(
    'Could not play the sound of a message',
    name: 'tinode_flutter_chat',
    error: error,
    stackTrace: stackTrace,
  );
}
