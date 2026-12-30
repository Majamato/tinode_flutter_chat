import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_controller.dart';
import 'package:tinode_flutter_chat/src/chats/data/no_message_sound.dart';
import 'package:tinode_flutter_chat/src/chats/domain/call_record.dart';
import 'package:tinode_flutter_chat/src/chats/domain/message_sound.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/session/application/background_policy.dart';
import 'package:tinode_flutter_chat/src/voice/application/voice_recorder_controller.dart';
import 'package:tinode_flutter_chat/src/voice/domain/voice_recorder_state.dart';

part 'message_sound_controller.g.dart';

/// The shortest time between two sounds, so a burst of messages doesn't
/// rattle.
const messageSoundInterval = Duration(seconds: 1);

/// How the sound of a message plays: silent, unless `createTinodeContainer`
/// overrides it with the device's; tests override it with a fake.
@Riverpod(keepAlive: true)
MessageSoundFactory messageSoundFactory(Ref ref) => NoMessageSound.new;

/// The sound of a message, for as long as the container lives.
@Riverpod(keepAlive: true)
MessageSound messageSound(Ref ref) {
  final sound = ref.watch(messageSoundFactoryProvider)();
  ref.onDispose(sound.dispose);
  return sound;
}

/// Plays a sound when someone else's message arrives in the open chat
/// [topic], also a muted one, as no notification tells of it. Only live
/// messages sound, not those fetched as the chat opens or catches up.
///
/// It is silent while the app is hidden, when a push notifies instead, and
/// during a call or a recording, which the microphone would pick it up in.
@riverpod
class MessageSoundController extends _$MessageSoundController {
  DateTime? _lastPlayed;

  @override
  void build(String topic) {
    final session = ref.watch(activeSessionProvider);
    final me = ref.watch(currentUserIdProvider);
    if (session == null || me == null) {
      return;
    }
    final arrivals = session.messages
        .where((m) => m.topic == topic && _sounds(m, me: me))
        .listen((_) => _arrived());
    ref.onDispose(() => unawaited(arrivals.cancel()));
  }

  /// A call rings by itself, and an update changes a message already there.
  static bool _sounds(DataMessage message, {required String me}) =>
      message.from != me &&
      CallRecord.fromHead(message.head) == null &&
      message.head?.replacesSeq == null;

  void _arrived() {
    if (!ref.read(backgroundPolicyProvider) || _microphoneInUse) {
      return;
    }
    final now = clock.now();
    if (_lastPlayed case final last?
        when now.difference(last) < messageSoundInterval) {
      return;
    }
    _lastPlayed = now;
    ref.read(messageSoundProvider).play();
  }

  bool get _microphoneInUse {
    final call = ref.read(callControllerProvider);
    final recorder = voiceRecorderControllerProvider(topic);
    return call != null && !call.isOver ||
        ref.exists(recorder) && ref.read(recorder) is VoiceRecording;
  }
}
