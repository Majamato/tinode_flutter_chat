import 'package:tinode_dart_client/tinode_dart_client.dart';

/// Whether to tell the user about [push]; see `TinodePushNames.notify`. [me]
/// is the user, and [read] the seq they read the chat up to, as far as the
/// device knows. With [obeySilent] the server's `silent` is final: no session
/// of the app lives to know better.
bool pushNotifies(
  TinodePush push, {
  required bool obeySilent,
  String? me,
  int read = 0,
}) {
  if (obeySilent && push.silent || push.from != null && push.from == me) {
    return false;
  }
  return switch (push) {
    MessagePush(callState: _?) || MessagePush(replaces: _?) => false,
    MessagePush(:final seq) => seq == null || seq > read,
    SubscriptionPush(:final topic) => TopicKind.of(topic) != TopicKind.direct,
    ReadPush() => false,
  };
}
