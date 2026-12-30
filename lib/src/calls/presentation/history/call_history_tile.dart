import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_controller.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_history_entry.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/call_record_texts.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_screen.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_avatar.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_title.dart';
import 'package:tinode_flutter_chat/src/session/application/session_inputs.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/chat_time_format.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/chat_icon_size.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/tinode_chat_icons.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/photo_row.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';

/// One call in the calls history or the call search, a [PhotoRow] as in the
/// chat list: the chat's avatar and name (in the missed-call colour when
/// the user missed it) and the time; the direction, kind and how it went;
/// and a button to the chat. A tap calls back, by the same kind when the
/// host offers it, while the chat can be called and no other call runs.
/// Watches the host's call kinds, whether the chat can be called and
/// whether a call runs; its row watches the call.
class CallHistoryTile extends ConsumerWidget {
  const CallHistoryTile({required this.entry, super.key});

  static const double height = PhotoRow.height;

  final CallHistoryEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topic = entry.topic;
    final audioOnly = ref.watch(
      tinodeChatFeaturesProvider.select(entry.callBackAudioOnly),
    );
    final callable = ref.watch(callsAvailableProvider(topic));
    final busy = ref.watch(
      callControllerProvider.select((c) => c != null && !c.isOver),
    );
    final strings = TinodeChatStrings.of(context);
    final theme = Theme.of(context);
    final chat = TinodeChatTheme.of(context);
    final muted = theme.colorScheme.outline;
    final accent = entry.missed ? chat.missedCallColor : chat.iconPassiveColor;
    final call = entry.call;
    final kind = call.audioOnly ? strings.voiceCall : strings.videoCall;
    final how = '$kind · ${call.status(strings, outgoing: entry.outgoing)}';
    return Semantics(
      onTapHint: strings.callBack,
      child: InkWell(
        onTap: audioOnly == null || !callable || busy
            ? null
            : () => unawaited(
                ref
                    .read(callControllerProvider.notifier)
                    .start(topic, audioOnly: audioOnly),
              ),
        child: PhotoRow(
          photo: ChatAvatar(topic: topic, radius: PhotoRow.photoRadius),
          title: DefaultTextStyle.merge(
            style: TextStyle(color: entry.missed ? chat.missedCallColor : null),
            child: ChatTitle(topic: topic),
          ),
          time: Text(
            MaterialLocalizations.of(
              context,
            ).chatListTime(entry.time, yesterday: strings.yesterday),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          subtitle: Row(
            spacing: 5,
            children: [
              Icon(
                call.icon(
                  TinodeChatIcons.of(context),
                  outgoing: entry.outgoing,
                ),
                size: ChatIconSize.small,
                color: accent,
              ),
              Flexible(
                child: Text(
                  how,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ),
            ],
          ),
          action: IconButton(
            tooltip: strings.openChat,
            color: chat.iconColor,
            onPressed: () => ChatScreen.open(context, topic),
            icon: Icon(TinodeChatIcons.of(context).openChat),
          ),
        ),
      ),
    );
  }
}
