import 'package:flutter/material.dart';

/// The tail of a bubble, in the bubble's [color]: at its bottom left, or
/// mirrored at its bottom right for the user's own. Decoration only.
///
/// The chat's bubbles have [BubbleTail.curved], which flows out of the
/// bubble's side. The plain one is a small point under the corner, for a
/// host's own bubbles, e.g. on its login screen.
class BubbleTail extends StatelessWidget {
  /// A small point, [overhang] below its bubble.
  const BubbleTail({required this.color, required this.own, super.key})
    : curved = false;

  /// A curve out of the bubble's side, [sideOverhang] past it, its tip level
  /// with the bubble's bottom.
  const BubbleTail.curved({required this.color, required this.own, super.key})
    : curved = true;

  static const size = Size(16, 12);

  /// How far the pointed tail reaches below its bubble.
  static const overhang = 7.0;

  static const curvedSize = Size(17, 21);

  /// How far the curved tail reaches past its bubble's side.
  static const sideOverhang = 7.0;

  /// The curved tail at the right of a bubble, in [curvedSize].
  static Path curvedPath() => Path()
    ..moveTo(10, 0)
    ..lineTo(10, 6)
    ..cubicTo(10, 13, 12.5, 18, 16.7, 20.1)
    ..cubicTo(17.3, 20.4, 17.1, 21, 16.4, 21)
    ..cubicTo(10.8, 21.3, 6, 19.8, 2.5, 16.8)
    ..lineTo(0, 10)
    ..lineTo(0, 0)
    ..close();

  final bool curved;

  final Color color;
  final bool own;

  @override
  Widget build(BuildContext context) {
    if (curved) {
      // Drawn for the right side, where the own bubbles are, or others'
      // where the text runs right to left.
      final right = own == (Directionality.of(context) == TextDirection.ltr);
      return Transform.flip(
        flipX: !right,
        child: CustomPaint(size: curvedSize, painter: _CurvePainter(color)),
      );
    }
    return Transform.flip(
      flipX: own,
      child: CustomPaint(size: size, painter: _TailPainter(color)),
    );
  }
}

class _CurvePainter extends CustomPainter {
  _CurvePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawPath(BubbleTail.curvedPath(), Paint()..color = color);

  @override
  bool shouldRepaint(_CurvePainter old) => old.color != color;
}

class _TailPainter extends CustomPainter {
  _TailPainter(this.color);

  final Color color;

  /// The design's tail (`M6.6 0.6 L0 11.6 L15.4 3.9 Z`), with its base
  /// reaching into the bubble: the base points sit inside the rounded
  /// corner, and inside the 4 px rim around a photo, so the tail never
  /// floats apart from its bubble.
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(7.4, 0.4)
      ..lineTo(0, 11.6)
      ..lineTo(15.4, 3.9)
      ..lineTo(11, -0.5)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TailPainter old) => old.color != color;
}
