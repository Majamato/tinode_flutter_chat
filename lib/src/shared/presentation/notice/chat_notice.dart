import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/chat_icon_size.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/notice/chat_notice_kind.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';

/// The capsule of a notice: a round mark with [icon], coloured by [kind],
/// and [message], on a floating card as wide as its text.
///
/// It rises and grows into place with the animation of the [SnackBar] it is
/// in, so its copies (one per scaffold) move as one, and none starts over
/// when a page closes and uncovers it. Outside one, as when Flutter flies it
/// to a page of the host's, it is in place. With Reduce motion it only
/// fades. Watches nothing.
class ChatNotice extends StatelessWidget {
  const ChatNotice({
    required this.kind,
    required this.icon,
    required this.message,
    super.key,
  });

  static const _maxWidth = 480.0;
  static const _minHeight = 44.0;
  static const _markSize = 28.0;
  static const _rise = 16.0;

  /// The snack bar fades in from .4 to .6 of its animation: the capsule
  /// moves from when it starts to show, and the mark pops just after.
  static const _entry = Interval(0.4, 1);
  static const _pop = Interval(0.55, 1);

  final ChatNoticeKind kind;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chat = TinodeChatTheme.of(context);
    final (markColor, onMarkColor) = switch (kind) {
      ChatNoticeKind.success => (chat.actionColor, chat.onActionColor),
      ChatNoticeKind.failure => (
        theme.colorScheme.error,
        theme.colorScheme.onError,
      ),
    };
    final animation = MediaQuery.disableAnimationsOf(context)
        ? null
        : context.findAncestorWidgetOfExactType<SnackBar>()?.animation;
    final entry = animation ?? kAlwaysCompleteAnimation;
    final mark = ScaleTransition(
      scale: entry.drive(
        Tween<double>(begin: 0.4, end: 1)
            .chain(CurveTween(curve: chat.springCurve))
            .chain(CurveTween(curve: _pop)),
      ),
      child: Container(
        width: _markSize,
        height: _markSize,
        decoration: BoxDecoration(color: markColor, shape: BoxShape.circle),
        child: Icon(icon, size: ChatIconSize.small, color: onMarkColor),
      ),
    );
    final capsule = Container(
      constraints: const BoxConstraints(
        minHeight: _minHeight,
        maxWidth: _maxWidth,
      ),
      // With the edge, 8 px around the mark.
      padding: const EdgeInsetsDirectional.fromSTEB(7.5, 7.5, 17.5, 7.5),
      decoration: BoxDecoration(
        color: chat.cardColor,
        // Half the height of one line: a capsule, and still a soft card
        // when the text wraps.
        borderRadius: BorderRadius.circular(_minHeight / 2),
        border: Border.all(color: chat.glassEdgeColor, width: 0.5),
        boxShadow: [
          BoxShadow(
            color: chat.glassShadowColor.withValues(
              alpha: (chat.glassShadowColor.a * 2).clamp(0, 1),
            ),
            blurRadius: 34,
            spreadRadius: -10,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          const SizedBox(width: 10),
          Flexible(
            // Not Text.style: that would keep what else the page around the
            // caller set, such as a single line.
            child: DefaultTextStyle(
              style: theme.textTheme.bodyMedium!.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
              child: Text(message),
            ),
          ),
        ],
      ),
    );
    return Align(
      heightFactor: 1,
      child: AnimatedBuilder(
        animation: entry,
        builder: (context, child) {
          final t = chat.springCurve.transform(_entry.transform(entry.value));
          return Transform.translate(
            offset: Offset(0, _rise * (1 - t)),
            child: Transform.scale(scale: 0.92 + 0.08 * t, child: child),
          );
        },
        child: capsule,
      ),
    );
  }
}
