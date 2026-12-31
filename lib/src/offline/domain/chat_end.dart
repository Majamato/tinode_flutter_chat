import 'package:tinode_dart_client/tinode_dart_client.dart';

/// A chat of the user's came to its end on the server, by something this
/// device didn't do.
final class ChatEnd {
  /// The user deleted the chat on another device: nothing of it stays here.
  const ChatEnd.forgotten(this.topic) : kept = null;

  /// The user is out of the group, or the other user of a direct chat
  /// deleted their account. [kept] is what stays, to be read only: its
  /// `Subscription.deleted` is set.
  ChatEnd.lost(Subscription this.kept) : topic = kept.topic!;

  final String topic;
  final Subscription? kept;
}
