import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_screen.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_avatar.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_last_message_time.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_muted_icon.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_online_dot.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_preview_line.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_title.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_unread_badge.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/photo_row.dart';

/// One chat in the list, a [PhotoRow]: the avatar with the online dot; the
/// name, the muted icon and the time; then the preview line and the unread
/// badge.
///
/// Watches nothing: each part watches its own field, so a new message
/// rebuilds only the time and the unread badge.
class ChatListTile extends StatelessWidget {
  const ChatListTile({required this.topic, super.key});

  static const double height = PhotoRow.height;

  final String topic;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => ChatScreen.open(context, topic),
      child: PhotoRow(
        photo: Stack(
          clipBehavior: Clip.none,
          children: [
            ChatAvatar(topic: topic, radius: PhotoRow.photoRadius),
            PositionedDirectional(
              end: 1,
              bottom: 1,
              child: ChatOnlineDot(topic: topic),
            ),
          ],
        ),
        title: Row(
          children: [
            Flexible(child: ChatTitle(topic: topic)),
            ChatMutedIcon(topic: topic),
          ],
        ),
        time: ChatLastMessageTime(topic: topic),
        subtitle: ChatPreviewLine(topic: topic),
        badge: ChatUnreadBadge(topic: topic),
      ),
    );
  }
}
