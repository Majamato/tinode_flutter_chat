import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_members_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/editing_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/message_deletion.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/read_by_sheet.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outgoing_message.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/chat_sheet.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/chat_sheet_action.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/failure_message.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/tinode_chat_icons.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// What the user can do with message [seq]: edit their own text; retry (once
/// it failed, under why) or discard an edit not sent yet; see who read it
/// (their own, in a group); delete it for themselves, or for everyone while
/// the server lets them.
class MessageActionsSheet extends ConsumerWidget {
  const MessageActionsSheet({
    required this.topic,
    required this.seq,
    super.key,
  });

  final String topic;
  final int seq;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final icons = TinodeChatIcons.of(context);
    final strings = TinodeChatStrings.of(context);
    final forEveryone = ref.watch(canDeleteForEveryoneProvider(topic, seq));
    final readBy = ref.watch(showsReadByProvider(topic, seq));

    final canEdit = ref.watch(canEditMessageProvider(topic, seq));
    final edit = ref.watch(messageEditProvider(topic, seq));
    final chat = ref.read(chatControllerProvider(topic).notifier);

    return ChatSheet(
      title: switch (edit?.failure) {
        final failure? => failureMessage(strings, failure),
        null => null,
      },
      children: [
        if (edit != null && edit.status == OutgoingStatus.failed)
          ChatSheetAction(
            icon: icons.retry,
            label: strings.retry,
            onTap: () => _onEdit(context, edit, chat.retry),
          ),
        if (canEdit)
          ChatSheetAction(
            icon: icons.edit,
            label: strings.edit,
            onTap: () => _edit(context, ref),
          ),
        if (edit != null && edit.status != OutgoingStatus.sending)
          ChatSheetAction(
            icon: icons.close,
            label: strings.discardEdit,
            onTap: () => _onEdit(context, edit, chat.discard),
          ),
        if (readBy)
          ChatSheetAction(
            icon: icons.readBy,
            label: strings.readBy,
            onTap: () => _showReadBy(context),
          ),
        ChatSheetAction(
          icon: icons.delete,
          label: strings.deleteForMe,
          onTap: () => _delete(context, ref, forEveryone: false),
        ),
        if (forEveryone)
          ChatSheetAction(
            icon: icons.deleteForever,
            label: strings.deleteForEveryone,
            destructive: true,
            onTap: () => _delete(context, ref, forEveryone: true),
          ),
      ],
    );
  }

  /// Closes the sheet and opens the message in the composer.
  void _edit(BuildContext context, WidgetRef ref) {
    final editing = ref.read(editingControllerProvider(topic).notifier);
    Navigator.of(context).pop();
    editing.start(seq);
  }

  /// Closes the sheet and runs [action] on [edit] without waiting for it.
  void _onEdit(
    BuildContext context,
    OutgoingMessage edit,
    Future<void> Function(String clientId) action,
  ) {
    Navigator.of(context).pop();
    unawaited(action(edit.clientId).then((_) {}, onError: (_) {}));
  }

  /// Swaps this sheet for the one listing who read the message.
  void _showReadBy(BuildContext context) {
    Navigator.of(context).pop();
    unawaited(
      showChatSheet<void>(
        context,
        builder: (_) => ReadBySheet(topic: topic, seq: seq),
      ),
    );
  }

  /// Closes the sheet and deletes this message without waiting for it.
  void _delete(
    BuildContext context,
    WidgetRef ref, {
    required bool forEveryone,
  }) {
    Navigator.of(context).pop();
    unawaited(
      ref.read(chatControllerProvider(topic).notifier).delete({
        seq,
      }, forEveryone: forEveryone),
    );
  }
}
