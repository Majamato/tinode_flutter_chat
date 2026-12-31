import 'dart:async';

import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/edited_message.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/voice/application/voice_recorder_controller.dart';
import 'package:tinode_flutter_chat/src/voice/domain/voice_recorder_state.dart';

part 'editing_controller.g.dart';

/// The message of one open chat that the user is editing, or null. It ends
/// with [finish], when the message is deleted, or with the chat.
@riverpod
class EditingController extends _$EditingController {
  @override
  EditedMessage? build(String topic) {
    final deletions = ref
        .watch(activeSessionProvider)
        ?.deletions
        .where((d) => d.topic == topic && !d.restored)
        .listen((deletion) {
          if (state case final edited?
              when deletion.ranges.any((r) => r.contains(edited.seq))) {
            state = null;
          }
        });
    ref.onDispose(() => unawaited(deletions?.cancel()));
    return null;
  }

  /// Starts editing message [seq], from its text as the chat shows it.
  void start(int seq) {
    final chat = ref.read(chatControllerProvider(topic));
    final text = chat.editOf(seq)?.content.text ?? chat.bySeq[seq]?.caption;
    if (text != null) {
      state = EditedMessage(seq: seq, text: text);
    }
  }

  /// Ends it, whether saved or not.
  void finish() => state = null;
}

/// Whether the user can edit message [seq]: see `ChatMessage.isEditable`.
@riverpod
bool canEditMessage(Ref ref, String topic, int seq) =>
    (ref.watch(chatMessageProvider(topic, seq).select((m) => m?.isEditable)) ??
        false) &&
    (ref.watch(chatSummaryProvider(topic).select((chat) => chat?.canWrite)) ??
        true) &&
    // The recording has the composer's place.
    !ref.watch(
      voiceRecorderControllerProvider(topic).select((s) => s is VoiceRecording),
    );
