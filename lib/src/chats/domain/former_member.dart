import 'package:tinode_flutter_chat/src/shared/domain/avatar_image.dart';
import 'package:tinode_flutter_chat/src/shared/domain/value_object.dart';

/// Someone who wrote in a group and is no longer in it, as the server knows
/// them now.
final class FormerMember with ValueObject {
  /// They left, or were removed. [name] is null when they have none.
  const FormerMember({this.name, this.photo}) : accountDeleted = false;

  /// They deleted their account: the server keeps nothing of them but
  /// their messages.
  const FormerMember.accountDeleted()
    : name = null,
      photo = null,
      accountDeleted = true;

  final String? name;
  final AvatarImage? photo;
  final bool accountDeleted;

  @override
  List<Object?> get props => [name, photo, accountDeleted];
}
