import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/chats/application/edit_group_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/application/new_group_photo_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/presentation/step_button.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// Saves the group's [name] and photo. Disabled while the name is blank or
/// the photo is being read, a spinner while it saves; the only part of the
/// screen that rebuilds for either.
class SaveGroupButton extends ConsumerWidget {
  const SaveGroupButton({
    required this.topic,
    required this.name,
    required this.onSave,
    super.key,
  });

  final String topic;
  final TextEditingController name;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saving = ref.watch(
      editGroupControllerProvider(topic).select((s) => s.isLoading),
    );
    final readingPhoto = ref.watch(
      newGroupPhotoControllerProvider.select((s) => s.isLoading),
    );
    final label = TinodeChatStrings.of(context).save;
    return ValueListenableBuilder(
      valueListenable: name,
      builder: (context, value, _) => StepButton(
        label: label,
        busy: saving,
        onPressed: readingPhoto || value.text.trim().isEmpty ? null : onSave,
      ),
    );
  }
}
