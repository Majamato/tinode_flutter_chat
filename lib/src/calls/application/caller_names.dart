import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/calls/domain/caller_names.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/load_status.dart';

part 'caller_names.g.dart';

/// Who may call the user, as the chat list names them; null until it is
/// loaded, and once logged out. It loads the list, which shows the user
/// online: only for an app on screen.
@Riverpod(keepAlive: true)
CallerNames? callerNames(Ref ref) {
  final list = ref.watch(chatListControllerProvider);
  if (list.status != LoadStatus.ready) {
    return null;
  }
  return CallerNames({
    for (final chat in list.byTopic.values)
      if (chat.kind == TopicKind.direct &&
          !chat.accountDeleted &&
          chat.title != chat.topic)
        chat.topic: chat.title,
  });
}
