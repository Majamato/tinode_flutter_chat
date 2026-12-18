import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store.dart';
import 'package:tinode_flutter_chat/src/push/domain/push_notifies.dart';
import 'package:tinode_flutter_chat/src/push/domain/tinode_push_names.dart';

/// The names [store], the cache of the user [me], holds for a notification
/// of [push]: its chat's, and in a group its sender's; and whether to show
/// one (see [pushNotifies]).
Future<TinodePushNames> storedPushNames(
  ChatStore store,
  TinodePush push, {
  required String me,
  required bool obeySilent,
}) async {
  final topic = push.topic;
  final stored = await store.chat(topic);
  final sender = switch (push.from) {
    final from? when TopicKind.of(topic) == TopicKind.group =>
      (await store.member(topic, from))?.public?.name,
    _ => null,
  };
  return TinodePushNames(
    chat: _shown(stored?.public?.name),
    sender: _shown(sender),
    notify: pushNotifies(
      push,
      me: me,
      read: stored?.read ?? 0,
      obeySilent: obeySilent,
    ),
  );
}

String? _shown(String? name) => switch (name?.trim()) {
  final shown? when shown.isNotEmpty => shown,
  _ => null,
};
