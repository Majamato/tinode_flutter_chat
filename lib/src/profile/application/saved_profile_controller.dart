import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_flutter_chat/src/attachments/application/attachment_file.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/local_file.dart';
import 'package:tinode_flutter_chat/src/profile/domain/my_profile.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';

part 'saved_profile_controller.g.dart';

/// The user's own profile as this device last had it; null when it never
/// did. Never asks the server: `ProfileController` does, and says here what
/// it found.
@riverpod
class SavedProfileController extends _$SavedProfileController {
  @override
  Future<MyProfile?> build() async {
    final stored = await ref.watch(activeSessionProvider)?.storedProfile();
    return stored == null ? null : MyProfile(stored);
  }

  void replace(MyProfile profile) => state = AsyncData(profile);
}

/// The file of the saved profile's photo given by ref, if this device has
/// it. Never downloads it.
@riverpod
Future<LocalFile?> savedProfilePhoto(Ref ref) async {
  final photoRef = ref.watch(
    savedProfileControllerProvider.select((p) => p.value?.photo?.ref),
  );
  final session = ref.watch(activeSessionProvider);
  if (photoRef == null ||
      session == null ||
      await session.cachedFile(photoRef) == null ||
      !ref.mounted) {
    return null;
  }
  // From the cache, and held for the avatars that watch the same file.
  return ref.watch(attachmentFileProvider(photoRef).future);
}
