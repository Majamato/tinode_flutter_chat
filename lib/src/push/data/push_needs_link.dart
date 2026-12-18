import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store.dart';

/// Whether [push] needs the server: a message the cache [store] hasn't
/// marked received, or a chat it lacks or lost.
Future<bool> pushNeedsLink(ChatStore store, TinodePush push) async =>
    switch (push) {
      MessagePush(:final topic, seq: final seq?) =>
        ((await store.chat(topic))?.received ?? 0) < seq,
      SubscriptionPush(:final topic) => switch (await store.chat(topic)) {
        null => true,
        final chat => chat.deleted != null,
      },
      _ => false,
    };
