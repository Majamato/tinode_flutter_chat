import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/domain/former_member.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/shared/domain/avatar_image.dart';

part 'former_member.g.dart';

/// Who [userId], the sender of a group's message who is no longer in it, is:
/// a group tells neither who left it nor that someone deleted their account.
/// Asked once per session; without an answer it stays null and is asked
/// again on the next connect.
@riverpod
Future<FormerMember?> formerMember(Ref ref, String userId) async {
  final session = ref.watch(activeSessionProvider);
  if (session == null) {
    return null;
  }
  final link = ref.keepAlive();
  try {
    final description = await session.description(userId);
    if (description != null) {
      final public = description.public;
      final name = public?.name?.trim();
      return FormerMember(
        name: name == null || name.isEmpty ? null : name,
        photo: AvatarImage.tryParse(public?.photo),
      );
    }
  } on ServerException catch (e) {
    if (e.code == 404) {
      return const FormerMember.accountDeleted();
    }
  } on Object {
    // Asked again below.
  }
  link.close();
  if (ref.mounted) {
    final connects = session.statusChanges
        .where((status) => status is Connected)
        .listen((_) => ref.invalidateSelf());
    ref.onDispose(() => unawaited(connects.cancel()));
  }
  return null;
}
