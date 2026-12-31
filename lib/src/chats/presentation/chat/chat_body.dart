import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/load_status.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_skeleton.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/message_list.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/error_retry_view.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// A skeleton of the messages or the messages, which scroll under the
/// bars, or an error between them; or that the messages are gone, when the
/// other user deleted their account and none are on this device. Rebuilds
/// only when the load status or that does. While it is shown the chat stays
/// attached.
class ChatBody extends ConsumerWidget {
  const ChatBody({required this.topic, super.key});

  final String topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (status, failure, isEmpty) = ref.watch(
      chatControllerProvider(
        topic,
      ).select((s) => (s.status, s.failure, s.seqs.isEmpty)),
    );
    final accountDeleted = ref.watch(
      chatSummaryProvider(
        topic,
      ).select((chat) => chat?.accountDeleted ?? false),
    );
    return switch (status) {
      LoadStatus.loading => const ChatSkeleton(),
      LoadStatus.failed => SafeArea(
        child: ErrorRetryView(
          failure: failure ?? ChatFailure.unexpected,
          // A chat that is gone stays gone.
          onRetry: failure == ChatFailure.gone
              ? null
              : ref.read(chatControllerProvider(topic).notifier).reload,
        ),
      ),
      LoadStatus.ready when isEmpty && accountDeleted => const _MessagesGone(),
      LoadStatus.ready => MessageList(topic: topic),
    };
  }
}

/// Says that the chat's messages can't be had any more. Watches nothing.
class _MessagesGone extends StatelessWidget {
  const _MessagesGone();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          TinodeChatStrings.of(context).chatMessagesGone,
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}
