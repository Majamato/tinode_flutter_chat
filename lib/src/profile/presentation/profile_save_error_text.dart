import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/attachments/presentation/attachment_error_message.dart';
import 'package:tinode_flutter_chat/src/profile/application/profile_photo_controller.dart';
import 'package:tinode_flutter_chat/src/profile/application/profile_save_controller.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/failure_message.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/form_error_text.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// Why saving the profile, or its new photo, failed, if it did.
class ProfileSaveErrorText extends ConsumerWidget {
  const ProfileSaveErrorText({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = TinodeChatStrings.of(context);
    final failure = ref.watch(profileSaveFailureProvider);
    final photoError = ref.watch(profilePhotoErrorProvider);
    return FormErrorText(
      message: switch ((failure, photoError)) {
        (final failure?, _) => failureMessage(strings, failure),
        (_, final error?) => attachmentErrorMessage(strings, error),
        _ => null,
      },
    );
  }
}
