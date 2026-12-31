import 'package:flutter/painting.dart';
import 'package:tinode_flutter_chat/src/shared/domain/value_object.dart';

/// The colors of the chat's wallpaper: three soft glows over a [base],
/// under small line drawings.
///
/// `TinodeChatTheme.fromPalette` makes one from the palette. Set
/// `TinodeChatTheme.wallpaper` to change it.
final class TinodeWallpaper with ValueObject {
  /// Creates a wallpaper with every color given.
  const TinodeWallpaper({
    required this.base,
    required this.topRight,
    required this.left,
    required this.bottomRight,
    required this.bottomRightEdge,
    required this.doodles,
  });

  /// Under everything.
  final Color base;

  /// The glow in the top right corner.
  final Color topRight;

  /// The glow at the left, a little above the middle.
  final Color left;

  /// The heart of the glow in the bottom right corner.
  final Color bottomRight;

  /// Halfway out of that glow, before it clears: the hue between it and
  /// [base], so the two never mix to a muddy grey.
  final Color bottomRightEdge;

  /// The line drawings; mostly transparent.
  final Color doodles;

  /// The wallpaper [t] of the way from [a] to [b]; the nearer one when
  /// either is null.
  static TinodeWallpaper? lerp(
    TinodeWallpaper? a,
    TinodeWallpaper? b,
    double t,
  ) {
    if (a == null || b == null) {
      return t < 0.5 ? a : b;
    }
    Color color(Color a, Color b) => Color.lerp(a, b, t)!;
    return TinodeWallpaper(
      base: color(a.base, b.base),
      topRight: color(a.topRight, b.topRight),
      left: color(a.left, b.left),
      bottomRight: color(a.bottomRight, b.bottomRight),
      bottomRightEdge: color(a.bottomRightEdge, b.bottomRightEdge),
      doodles: color(a.doodles, b.doodles),
    );
  }

  @override
  List<Object?> get props => [
    base,
    topRight,
    left,
    bottomRight,
    bottomRightEdge,
    doodles,
  ];
}
