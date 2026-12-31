import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// The chat's name, on one line, or that it was with a deleted account when
/// this device doesn't know whose. Used by list tiles and the chat's app bar.
class ChatTitle extends ConsumerWidget {
  const ChatTitle({required this.topic, super.key});

  final String topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = ref.watch(
      chatSummaryProvider(topic).select((chat) => chat?.title ?? topic),
    );
    return Text(
      title.isEmpty ? TinodeChatStrings.of(context).deletedAccount : title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
