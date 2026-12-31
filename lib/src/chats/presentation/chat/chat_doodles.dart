import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The small line drawings scattered over the chat's wallpaper: bubbles,
/// phones, cameras, hearts and the like. One tile of them, to repeat.
abstract final class ChatDoodles {
  /// The size of a tile; the next one starts where it ends.
  static const tile = Size(256, 284);

  /// The width of their lines.
  static const strokeWidth = 1.5;

  /// The lines of one tile, to stroke with [strokeWidth].
  static final Path lines = _tile();

  static Path _tile() {
    final tile = Path();
    for (final (doodle, x, y, degrees) in _places) {
      // Turned around its middle.
      final turn = Matrix4.translationValues(x + 13, y + 12, 0)
        ..rotateZ(degrees * math.pi / 180)
        ..translateByDouble(-13, -12, 0, 1);
      tile.addPath(doodle(), Offset.zero, matrix4: turn.storage);
    }
    for (final dot in _dots) {
      tile.addOval(Rect.fromCircle(center: dot, radius: 1.6));
    }
    return tile;
  }
}

/// Each drawing with its place on the tile and its turn, in degrees.
const List<(Path Function(), double, double, double)> _places = [
  (_bubble, 18, 14, -12),
  (_heart, 88, 8, 10),
  (_microphone, 150, 20, -8),
  (_camera, 214, 10, 12),
  (_phone, 46, 66, 14),
  (_star, 116, 62, -14),
  (_smile, 182, 74, 8),
  (_cup, 8, 122, -6),
  (_note, 74, 120, 10),
  (_sound, 142, 126, -10),
  (_party, 212, 132, 12),
  (_camera, 38, 180, -14),
  (_bubble, 104, 184, 6),
  (_heart, 172, 186, -8),
  (_microphone, 226, 196, 10),
  (_star, 12, 236, 10),
  (_smile, 74, 238, -10),
  (_cup, 138, 240, 12),
  (_phone, 200, 246, -6),
];

/// The dots between them.
const List<Offset> _dots = [
  Offset(66, 44),
  Offset(136, 52),
  Offset(204, 56),
  Offset(30, 108),
  Offset(104, 108),
  Offset(172, 112),
  Offset(68, 168),
  Offset(134, 172),
  Offset(206, 180),
  Offset(52, 226),
  Offset(122, 226),
  Offset(188, 232),
];

Path _bubble() => Path()
  ..moveTo(4, 3)
  ..relativeLineTo(17, 0)
  ..relativeArcToPoint(
    const Offset(6, 6),
    radius: const Radius.elliptical(6, 6),
  )
  ..relativeLineTo(0, 3)
  ..relativeArcToPoint(
    const Offset(-6, 6),
    radius: const Radius.elliptical(6, 6),
  )
  ..lineTo(11, 18)
  ..relativeLineTo(-7, 6)
  ..relativeLineTo(1, -7)
  ..relativeArcToPoint(
    const Offset(-5, -6),
    radius: const Radius.elliptical(6, 6),
  )
  ..lineTo(0, 9)
  ..relativeArcToPoint(
    const Offset(4, -6),
    radius: const Radius.elliptical(6, 6),
  )
  ..close()
  ..moveTo(8, 10.5)
  ..relativeLineTo(0.1, 0)
  ..moveTo(13.5, 10.5)
  ..relativeLineTo(0.1, 0)
  ..moveTo(19, 10.5)
  ..relativeLineTo(0.1, 0);

Path _heart() => Path()
  ..moveTo(12, 21)
  ..cubicTo(4, 15, 1, 11, 1, 7)
  ..relativeArcToPoint(
    const Offset(11, -1.5),
    radius: const Radius.elliptical(5.5, 5.5),
  )
  ..arcToPoint(const Offset(23, 7), radius: const Radius.elliptical(5.5, 5.5))
  ..relativeCubicTo(0, 4, -3, 8, -11, 14)
  ..close();

Path _microphone() => Path()
  ..addRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(8, 1, 9, 15),
      const Radius.circular(4.5),
    ),
  )
  ..moveTo(4, 12)
  ..relativeArcToPoint(
    const Offset(17, 0),
    radius: const Radius.elliptical(8.5, 8.5),
    clockwise: false,
  )
  ..moveTo(12.5, 20.5)
  ..lineTo(12.5, 25);

Path _camera() => Path()
  ..moveTo(2, 7)
  ..relativeLineTo(5, 0)
  ..relativeLineTo(2.5, -4)
  ..relativeLineTo(8, 0)
  ..lineTo(20, 7)
  ..relativeLineTo(5, 0)
  ..relativeLineTo(0, 14)
  ..lineTo(2, 21)
  ..close()
  ..addOval(Rect.fromCircle(center: const Offset(13.5, 13.5), radius: 4.5));

Path _phone() => Path()
  ..moveTo(8, 2)
  ..lineTo(12, 9)
  ..lineTo(9, 12)
  ..relativeArcToPoint(
    const Offset(7, 7),
    radius: const Radius.elliptical(16, 16),
    clockwise: false,
  )
  ..relativeLineTo(3, -3)
  ..relativeLineTo(7, 4)
  ..relativeLineTo(0, 4)
  ..relativeCubicTo(-12, 3, -25, -10, -22, -22)
  ..close();

Path _star() => Path()
  ..moveTo(12, 1)
  ..relativeLineTo(3, 7)
  ..relativeLineTo(7.5, 0.6)
  ..relativeLineTo(-5.7, 5)
  ..relativeLineTo(1.8, 7.4)
  ..lineTo(12, 17)
  ..relativeLineTo(-6.6, 4)
  ..relativeLineTo(1.8, -7.4)
  ..relativeLineTo(-5.7, -5)
  ..lineTo(9, 8)
  ..close();

Path _smile() => Path()
  ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 11))
  ..moveTo(7, 14)
  ..relativeCubicTo(2, 5, 8, 5, 10, 0)
  ..moveTo(8, 8.5)
  ..relativeLineTo(0, 0.5)
  ..moveTo(16, 8.5)
  ..relativeLineTo(0, 0.5);

Path _cup() => Path()
  ..moveTo(3, 8)
  ..relativeLineTo(17, 0)
  ..relativeLineTo(0, 8)
  ..relativeArcToPoint(
    const Offset(-6, 6),
    radius: const Radius.elliptical(6, 6),
  )
  ..lineTo(9, 22)
  ..relativeArcToPoint(
    const Offset(-6, -6),
    radius: const Radius.elliptical(6, 6),
  )
  ..close()
  ..moveTo(20, 10)
  ..relativeLineTo(2, 0)
  ..relativeArcToPoint(
    const Offset(0, 7),
    radius: const Radius.elliptical(3, 3),
  )
  ..relativeLineTo(-2, 0)
  ..moveTo(8, 1)
  ..relativeCubicTo(-2, 2, 2, 2, 0, 4)
  ..moveTo(14, 1)
  ..relativeCubicTo(-2, 2, 2, 2, 0, 4);

Path _note() => Path()
  ..moveTo(8, 20)
  ..lineTo(8, 4)
  ..relativeLineTo(14, -3)
  ..relativeLineTo(0, 16)
  ..addOval(Rect.fromCircle(center: const Offset(5, 20), radius: 3.5))
  ..addOval(Rect.fromCircle(center: const Offset(19, 17), radius: 3.5));

Path _sound() => Path()
  ..moveTo(1, 12)
  ..relativeLineTo(2, 0)
  ..moveTo(7, 6)
  ..relativeLineTo(0, 12)
  ..moveTo(12, 1)
  ..relativeLineTo(0, 22)
  ..moveTo(17, 7)
  ..relativeLineTo(0, 10)
  ..moveTo(22, 4)
  ..relativeLineTo(0, 16)
  ..moveTo(27, 12)
  ..relativeLineTo(0.1, 0);

Path _party() => Path()
  ..moveTo(2, 20)
  ..lineTo(7, 5)
  ..relativeLineTo(12, 11)
  ..close()
  ..moveTo(14, 6)
  ..relativeCubicTo(0, -3, 3, -2, 3, -5)
  ..moveTo(19, 11)
  ..relativeCubicTo(3, 0, 2, -3, 6, -3)
  ..moveTo(22, 3)
  ..relativeLineTo(0.1, 0)
  ..moveTo(23, 17)
  ..relativeLineTo(0.1, 0);
