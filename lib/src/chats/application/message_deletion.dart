import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/shared/domain/delete_for_everyone_limit.dart';

part 'message_deletion.g.dart';

/// Whether the user can delete message [seq] for everyone: they may in this
/// chat, and the message isn't too old for the server. In a direct chat only
/// their own: the server lets both users delete any message there. In a
/// group, who may (its owner) moderates it. False until the server has said
/// its limit. Turns false by itself when the time is up.
@riverpod
bool canDeleteForEveryone(Ref ref, String topic, int seq) {
  final allowed = ref.watch(
    chatSummaryProvider(topic).select((chat) => chat?.canDeleteForEveryone),
  );
  final (sentAt, isOwn) = ref.watch(
    chatMessageProvider(
      topic,
      seq,
    ).select((message) => (message?.time, message?.isOwn ?? false)),
  );
  final server = ref.watch(activeSessionProvider)?.serverInfo;
  if (!(allowed ?? false) ||
      !isOwn && TopicKind.of(topic) != TopicKind.group ||
      sentAt == null ||
      server == null ||
      server.version.isEmpty) {
    return false;
  }
  final until = server.deletableForEveryoneUntil(sentAt);
  if (until == null) {
    return true;
  }
  final left = until.difference(clock.now());
  if (left <= Duration.zero) {
    return false;
  }
  // Nobody looks at a message's actions for a day, and a browser's timer
  // fires at once when set for longer than 24 days.
  if (left < const Duration(days: 1)) {
    final expiry = Timer(left, ref.invalidateSelf);
    ref.onDispose(expiry.cancel);
  }
  return true;
}
