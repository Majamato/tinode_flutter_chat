import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/attachments/presentation/local_image.dart';
import 'package:tinode_flutter_chat/src/profile/application/saved_profile_controller.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/avatar_photo_image.dart';

/// Shows nothing: reads the user's saved profile and decodes its photo
/// before the settings open, and holds both, so that `SettingsProfileTile`
/// has them in its first frame. Only what this device has: it never asks
/// the server. Watches the saved profile's photo and its file.
class SettingsProfileWarmUp extends ConsumerWidget {
  const SettingsProfileWarmUp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inline = ref.watch(
      savedProfileControllerProvider.select((p) => p.value?.photo?.bytes),
    );
    final file = ref.watch(savedProfilePhotoProvider).value;
    final image = switch ((inline, file)) {
      (final bytes?, _) => MemoryImage(bytes),
      (_, final file?) => localImage(file),
      _ => null,
    };
    if (image == null) {
      return const SizedBox.shrink();
    }
    // Never painted, but it decodes the picture and keeps it in memory.
    return Offstage(
      child: Image(
        image: avatarPhotoImage(image),
        excludeFromSemantics: true,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}
