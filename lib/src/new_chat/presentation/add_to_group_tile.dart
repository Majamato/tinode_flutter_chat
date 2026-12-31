import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/new_chat/application/add_to_group_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/presentation/add_to_group_screen.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/tinode_chat_icons.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// The group info's entry that adds members to the group [topic]; nothing
/// for who may not. Watches whether the user may.
class AddToGroupTile extends ConsumerWidget {
  const AddToGroupTile({required this.topic, super.key});

  final String topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(canAddToGroupProvider(topic))) {
      return const SizedBox.shrink();
    }
    return ListTile(
      leading: CircleAvatar(
        child: Icon(TinodeChatIcons.of(context).addMembers),
      ),
      title: Text(TinodeChatStrings.of(context).addMembersHint),
      onTap: () => unawaited(AddToGroupScreen.open(context, topic)),
    );
  }
}
