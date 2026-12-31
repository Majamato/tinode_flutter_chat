import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_actions_controller.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_presence_line.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_info/chat_exit_tile.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_info/chat_members_section.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_info/chat_photo.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_info/edit_group_button.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_title.dart';
import 'package:tinode_flutter_chat/src/shared/domain/tinode_screen.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/failure_message.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/glass_scaffold.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/notice/chat_notices.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/tinode_app_bar.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/tinode_back_button.dart';

/// About one chat: its photo, which a tap opens full screen, and name,
/// whether the peer of a direct chat is online or when they were last
/// seen, a group's members, and deleting or leaving it. A group's owner
/// can change its photo and name. A failed action shows in a notice.
class ChatInfoScreen extends ConsumerWidget {
  const ChatInfoScreen({required this.topic, super.key});

  /// Pushes the info of the chat named [topic] over the chat.
  static Future<void> open(BuildContext context, String topic) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => ChatInfoScreen(topic: topic)));

  final String topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(chatActionFailureProvider(topic), (_, failure) {
      if (failure != null) {
        final strings = TinodeChatStrings.of(context);
        ChatNotices.of(context).failure(failureMessage(strings, failure));
      }
    });
    final kind = TopicKind.of(topic);
    return GlassScaffold(
      screen: TinodeChatInfoScreen(topic),
      appBar: TinodeAppBar(
        title: Text(TinodeChatStrings.of(context).chatInfo),
        // The chevron alone: the chat's name is right below.
        leading: const TinodeBackButton(),
        actions: [EditGroupButton(topic: topic)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            Center(child: ChatPhoto(topic: topic, radius: 48)),
            const SizedBox(height: 12),
            Center(
              child: DefaultTextStyle.merge(
                style: Theme.of(context).textTheme.titleLarge,
                child: ChatTitle(topic: topic),
              ),
            ),
            Center(
              child: ChatPresenceLine(
                topic: topic,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 24),
            if (kind == TopicKind.group) ChatMembersSection(topic: topic),
            const Divider(),
            ChatExitTile(topic: topic),
          ],
        ),
      ),
    );
  }
}
