import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/load_status.dart';

part 'read_chats.g.dart';

/// The chats that have nothing new any more, for the host to take back their
/// notifications (`TinodeChat.onChatRead`): opened here, read on another
/// device, or gone. A chat may come more than once.
///
/// It goes by the chat list, since in a 1:1 chat the server's "read" push
/// names the reader, not the chat.
@Riverpod(keepAlive: true)
class ReadChats extends _$ReadChats {
  final _topics = StreamController<String>.broadcast();

  @override
  Raw<Stream<String>> build() {
    ref
      ..listen(chatListControllerProvider, (previous, next) {
        if (previous == null || next.status != LoadStatus.ready) {
          return;
        }
        for (final MapEntry(key: topic, value: chat)
            in previous.byTopic.entries) {
          if (chat.unread > 0 && (next.byTopic[topic]?.unread ?? 0) == 0) {
            _topics.add(topic);
          }
        }
      })
      ..onDispose(() => unawaited(_topics.close()));
    return _topics.stream;
  }

  /// The user sees [topic], e.g. a group they were just added to, which has
  /// nothing unread.
  void opened(String topic) => _topics.add(topic);
}
