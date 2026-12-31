import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/chats/domain/call_record.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/bubble_text_layout.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/call_record_texts.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/chat_icon_size.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/tinode_chat_icons.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';

/// The inside of a call message's bubble: a phone or a camera on a round
/// tint, the direction and kind beside it, and under that how the call went,
/// with the [footer] (the time and ticks) at the end of the same line where
/// it fits. Watches nothing; its bubble passes the record in.
class CallBubbleContent extends StatelessWidget {
  const CallBubbleContent({
    required this.call,
    required this.outgoing,
    required this.color,
    this.footer,
    super.key,
  });

  static const _disc = 38.0;

  final CallRecord call;

  /// The user made the call.
  final bool outgoing;

  /// Text color of the bubble.
  final Color color;

  /// The time and status.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final strings = TinodeChatStrings.of(context);
    final icons = TinodeChatIcons.of(context);
    final textTheme = Theme.of(context).textTheme;
    final theme = TinodeChatTheme.of(context);
    final failed =
        (outgoing ? theme.ownFailedColor : theme.peerFailedColor) ??
        theme.missedCallColor;
    final accent = call.failed
        ? failed
        : outgoing
        ? theme.ownAccentColor
        : theme.linkColor;
    final status = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(
          call.icon(icons, outgoing: outgoing),
          color: accent,
          size: ChatIconSize.tiny,
        ),
        Flexible(
          child: Text(
            call.status(strings, outgoing: outgoing),
            style: textTheme.bodySmall?.copyWith(
              color: call.failed ? failed : color,
            ),
          ),
        ),
      ],
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(
            dimension: _disc,
            child: Icon(
              call.audioOnly ? icons.voiceCall : icons.videoCall,
              color: accent,
              size: ChatIconSize.standard,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          // As wide as the wider line, so the footer sits at the end.
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  call.title(strings, outgoing: outgoing),
                  style: textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (footer case final footer?)
                  BubbleTextLayout(text: status, footer: footer)
                else
                  status,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
