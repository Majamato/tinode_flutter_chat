import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/chats/application/edit_group_controller.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_info/edit_group_screen.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/glass_icon_button.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/tinode_chat_icons.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// Opens the group's edit screen; nothing for who may not edit it. Watches
/// whether the user may.
class EditGroupButton extends ConsumerWidget {
  const EditGroupButton({required this.topic, super.key});

  final String topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(canEditGroupProvider(topic))) {
      return const SizedBox.shrink();
    }
    return GlassIconButton(
      icon: TinodeChatIcons.of(context).editName,
      tooltip: TinodeChatStrings.of(context).editGroup,
      onPressed: () => unawaited(EditGroupScreen.open(context, topic)),
    );
  }
}
