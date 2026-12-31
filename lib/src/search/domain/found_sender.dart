import 'package:tinode_flutter_chat/src/shared/domain/value_object.dart';

/// How a found message's result names its sender.
enum FoundSenderKind {
  /// The user.
  own,

  /// Named by the chat's title: the peer of a direct chat, or a channel.
  chat,

  /// A member of a group, by [FoundSender.name].
  member,
}

/// Who sent a found message, as its result names them.
final class FoundSender with ValueObject {
  const FoundSender.own()
    : kind = FoundSenderKind.own,
      name = null,
      accountDeleted = false;
  const FoundSender.chat()
    : kind = FoundSenderKind.chat,
      name = null,
      accountDeleted = false;

  /// Someone in a group, or who was; [name] is null while unknown, and for
  /// good when [accountDeleted].
  const FoundSender.member(this.name, {this.accountDeleted = false})
    : kind = FoundSenderKind.member;

  final FoundSenderKind kind;
  final String? name;

  /// They deleted their account.
  final bool accountDeleted;

  @override
  List<Object?> get props => [kind, name, accountDeleted];
}
