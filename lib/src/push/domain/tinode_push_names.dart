import 'package:meta/meta.dart';

/// What a notification for a push can name, as the chats kept on the device
/// have it: the [chat], and in a group the [sender] of the message. Either
/// is null when the device doesn't know it.
@immutable
final class TinodePushNames {
  const TinodePushNames({this.chat, this.sender, this.notify = true});

  final String? chat;
  final String? sender;

  /// Whether the push is worth a notification: a message the user hasn't
  /// read and didn't send, or a group they were added to. False for an edit,
  /// a call's later state, a read marker, a 1:1 chat someone only opened,
  /// and what the user has on screen.
  ///
  /// While the app lives in this process its session decides, whatever the
  /// server's `TinodePush.silent` says: the server sets that whenever one of
  /// the user's sessions is attached to the chat, also one that only fetches
  /// a push.
  final bool notify;

  @override
  bool operator ==(Object other) =>
      other is TinodePushNames &&
      other.chat == chat &&
      other.sender == sender &&
      other.notify == notify;

  @override
  int get hashCode => Object.hash(chat, sender, notify);

  @override
  String toString() =>
      'TinodePushNames(chat: $chat, sender: $sender, notify: $notify)';
}
