import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/bubble_tail.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';

/// The shape every message shares: own messages on the right, others on
/// the left, the [body] (which carries the time and status) and optionally
/// a [header] above it, e.g. the sender's name.
/// The last bubble of a run has a [tail], and the corners where two bubbles
/// of a run meet are tighter ([joinsAbove], [joinsBelow]), so a run reads as
/// one piece.
class BubbleFrame extends StatelessWidget {
  const BubbleFrame({
    required this.own,
    required this.body,
    this.header,
    this.tail = false,
    this.joinsAbove = false,
    this.joinsBelow = false,
    this.padding = textPadding,
    this.onLongPress,
    super.key,
  });

  /// Around text.
  static const textPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 4);

  /// Around a file or a recording.
  static const tilePadding = EdgeInsets.symmetric(horizontal: 12, vertical: 10);

  /// Around a call.
  static const callPadding = EdgeInsets.fromLTRB(9, 8, 12, 8);

  /// Around a photo. The bubble's corners then follow the photo's, this
  /// much further out.
  static const photoPadding = EdgeInsets.all(3);

  /// Bubbles take at most this share of the list's width.
  static const _maxWidthFactor = 0.78;

  final bool own;
  final Widget body;

  final Widget? header;

  /// Whether the bubble has its tail: it ends a run and the theme has
  /// tails.
  final bool tail;

  /// Whether a bubble of the same run sits right above or below.
  final bool joinsAbove;
  final bool joinsBelow;
  final EdgeInsets padding;

  /// Opens the message's actions.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = TinodeChatTheme.of(context);
    final color = own ? theme.ownBubbleColor : theme.peerBubbleColor;
    // Around a photo, an even rim: the photo's radius plus the padding.
    final radius = padding == photoPadding
        ? theme.photoRadius + photoPadding.top
        : theme.bubbleRadius;
    final joined = math.min(theme.joinedBubbleRadius ?? radius, radius);
    final above = Radius.circular(joinsAbove ? joined : radius);
    final below = Radius.circular(joinsBelow ? joined : radius);
    final round = Radius.circular(radius);
    final corners = BorderRadiusDirectional.only(
      topStart: own ? round : above,
      topEnd: own ? above : round,
      bottomStart: own ? round : below,
      bottomEnd: own ? below : round,
    );
    final showsTail = tail && theme.bubbleTail;
    Widget bubble = Container(
      padding: padding,
      decoration: BoxDecoration(color: color, borderRadius: corners),
      child: switch (header) {
        null => body,
        // As wide as the wider part.
        final header => IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [header, body],
          ),
        ),
      },
    );
    if (showsTail) {
      bubble = Stack(
        clipBehavior: Clip.none,
        children: [
          bubble,
          PositionedDirectional(
            start: own ? null : -BubbleTail.sideOverhang,
            end: own ? -BubbleTail.sideOverhang : null,
            bottom: 0,
            child: BubbleTail.curved(color: color, own: own),
          ),
        ],
      );
    }
    if (theme.bubbleShadowColor.a > 0) {
      final direction = Directionality.of(context);
      bubble = CustomPaint(
        painter: _ShadowPainter(
          color: theme.bubbleShadowColor,
          corners: corners.resolve(direction),
          tailOnRight: showsTail
              ? own == (direction == TextDirection.ltr)
              : null,
        ),
        child: bubble,
      );
    }
    return Align(
      alignment: own
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * _maxWidthFactor,
        ),
        child: GestureDetector(onLongPress: onLongPress, child: bubble),
      ),
    );
  }
}

/// The soft edge under a bubble and its tail, as one shape, so neither
/// casts a shadow on the other.
class _ShadowPainter extends CustomPainter {
  const _ShadowPainter({
    required this.color,
    required this.corners,
    required this.tailOnRight,
  });

  static const _drop = Offset(0, 1);
  static const _blur = MaskFilter.blur(BlurStyle.normal, 0.8);

  final Color color;
  final BorderRadius corners;

  /// The side with the tail, or null for none.
  final bool? tailOnRight;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = Path()..addRRect(corners.toRRect(Offset.zero & size));
    if (tailOnRight case final right?) {
      final Size(:width, :height) = BubbleTail.curvedSize;
      final top = size.height - height;
      final outer = size.width + BubbleTail.sideOverhang;
      final place = right
          ? Matrix4.translationValues(outer - width, top, 0)
          : (Matrix4.translationValues(width - BubbleTail.sideOverhang, top, 0)
              ..scaleByDouble(-1, 1, 1, 1));
      shape.addPath(
        BubbleTail.curvedPath(),
        Offset.zero,
        matrix4: place.storage,
      );
    }
    canvas.drawPath(
      shape.shift(_drop),
      Paint()
        ..color = color
        ..maskFilter = _blur,
    );
  }

  @override
  bool shouldRepaint(_ShadowPainter old) =>
      old.color != color ||
      old.corners != corners ||
      old.tailOnRight != tailOnRight;
}
