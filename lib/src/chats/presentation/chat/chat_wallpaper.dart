import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_doodles.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_wallpaper.dart';

/// Behind a chat's messages: the theme's glows and line drawings, or its
/// flat wallpaper color. Decoration only.
///
/// The drawn one is painted into a picture once and again only when its
/// size or colors change: the messages scroll over it, and drawing hundreds
/// of curves on each of those frames would cost battery and smoothness.
class ChatWallpaper extends StatelessWidget {
  const ChatWallpaper({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = TinodeChatTheme.of(context);
    final wallpaper = theme.wallpaper;
    if (wallpaper == null) {
      return ColoredBox(
        color: theme.wallpaperColor,
        child: const SizedBox.expand(),
      );
    }
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) => _DrawnWallpaper(
        wallpaper: wallpaper,
        size: constraints.biggest,
        pixelRatio: pixelRatio,
      ),
    );
  }
}

class _DrawnWallpaper extends StatefulWidget {
  const _DrawnWallpaper({
    required this.wallpaper,
    required this.size,
    required this.pixelRatio,
  });

  final TinodeWallpaper wallpaper;
  final Size size;
  final double pixelRatio;

  @override
  State<_DrawnWallpaper> createState() => _DrawnWallpaperState();
}

class _DrawnWallpaperState extends State<_DrawnWallpaper> {
  late ui.Image _picture = _draw();

  @override
  void didUpdateWidget(_DrawnWallpaper old) {
    super.didUpdateWidget(old);
    if (old.wallpaper != widget.wallpaper ||
        old.size != widget.size ||
        old.pixelRatio != widget.pixelRatio) {
      _picture.dispose();
      _picture = _draw();
    }
  }

  @override
  void dispose() {
    _picture.dispose();
    super.dispose();
  }

  ui.Image _draw() {
    final _DrawnWallpaper(:wallpaper, :size, :pixelRatio) = widget;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixelRatio);
    _paint(canvas, size, wallpaper);
    final picture = recorder.endRecording();
    // At least a pixel, as an image can't be empty.
    int pixels(double length) => (length * pixelRatio).ceil().clamp(1, 1 << 14);
    final image = picture.toImageSync(pixels(size.width), pixels(size.height));
    picture.dispose();
    return image;
  }

  static void _paint(Canvas canvas, Size size, TinodeWallpaper wallpaper) {
    canvas.drawRect(Offset.zero & size, Paint()..color = wallpaper.base);
    _glow(canvas, size, const Offset(0.85, 1), const Size(0.95, 0.5), [
      wallpaper.bottomRight,
      wallpaper.bottomRightEdge,
      wallpaper.bottomRightEdge.withValues(alpha: 0),
    ]);
    _glow(canvas, size, const Offset(0, 0.42), const Size(0.9, 0.6), [
      wallpaper.left,
      wallpaper.left.withValues(alpha: 0),
    ]);
    _glow(canvas, size, const Offset(1, 0), const Size(0.95, 0.6), [
      wallpaper.topRight,
      wallpaper.topRight.withValues(alpha: 0),
    ]);
    final lines = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ChatDoodles.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = wallpaper.doodles;
    const tile = ChatDoodles.tile;
    // From one tile before the edges, as drawings reach past their tile.
    for (var y = -tile.height; y < size.height; y += tile.height) {
      for (var x = -tile.width; x < size.width; x += tile.width) {
        canvas
          ..save()
          ..translate(x, y)
          ..drawPath(ChatDoodles.lines, lines)
          ..restore();
      }
    }
  }

  /// An oval glow of [colors], evenly spaced from its [center] out to its
  /// [radii], both as shares of [size].
  static void _glow(
    Canvas canvas,
    Size size,
    Offset center,
    Size radii,
    List<Color> colors,
  ) {
    final shader = RadialGradient(
      colors: colors,
      radius: 1,
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: 0.5));
    canvas
      ..save()
      ..translate(size.width * center.dx, size.height * center.dy)
      ..scale(size.width * radii.width, size.height * radii.height)
      ..drawCircle(Offset.zero, 1, Paint()..shader = shader)
      ..restore();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RawImage(
      image: _picture,
      width: widget.size.width,
      height: widget.size.height,
      fit: BoxFit.fill,
    ),
  );
}
