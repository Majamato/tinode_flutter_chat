import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/picked_file.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/profile/domain/my_profile.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

part 'edit_group_controller.g.dart';

/// Changing a group's name and photo, which only its owner may: loading
/// while it saves, an error when that failed. Needs the link.
@riverpod
class EditGroupController extends _$EditGroupController {
  @override
  AsyncValue<void> build(String topic) => const AsyncData(null);

  /// Names the group [name], and gives it [photo] when there is a new one.
  /// The photo is uploaded first, and a failed upload changes nothing.
  /// Returns whether it was saved; a blank [name] isn't.
  Future<bool> save({required String name, PickedFile? photo}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || state.isLoading) {
      return false;
    }
    state = const AsyncLoading();
    // The list outlives this screen, which may close while it saves.
    final chats = ref.read(chatListControllerProvider.notifier);
    final result = await AsyncValue.guard(() async {
      final session = ref.read(activeSessionProvider);
      if (session == null) {
        throw const ConnectionLostException();
      }
      final upload = photo == null
          ? null
          : await session.upload(
              photo.openRead,
              length: photo.length,
              filename: photo.name,
              mimeType: photo.mimeType,
            );
      // From the server's, so the rest of the profile stays as it is.
      final current =
          (await session.description(topic))?.public ?? const Profile();
      try {
        await session.updateGroup(
          topic,
          current.copyWith(
            name: trimmed,
            photo: upload == null
                ? null
                : ProfilePhoto(
                    type: MyProfile.photoType(photo?.mimeType),
                    ref: upload.ref,
                  ),
          ),
        );
      } on ServerException catch (e) {
        // It has this name and photo already.
        if (e.code != 304) {
          rethrow;
        }
      }
      // The server tells the other members and devices, not this one.
      chats.refreshChat(topic);
    });
    if (ref.mounted) {
      state = result;
    }
    return !result.hasError;
  }
}

/// Whether the user may change the group's name and photo: they own it.
@riverpod
bool canEditGroup(Ref ref, String topic) => ref.watch(
  chatSummaryProvider(topic).select((chat) => chat?.isOwner ?? false),
);
