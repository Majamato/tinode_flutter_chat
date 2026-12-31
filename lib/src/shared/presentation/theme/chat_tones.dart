import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/chat_neutrals.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/oklch.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_wallpaper.dart';

/// The colors behind a chat's messages and of their bubbles, all from the
/// brand's primary and accent. The one idea: every bubble is lighter
/// than the wallpaper in light mode, so it floats on it. See
/// `docs/design.md`.
final class ChatTones {
  ChatTones({required Color primary, required Color accent})
    : _brand = Oklch.of(primary),
      _accent = Oklch.of(accent);

  /// The hue of what failed.
  static const _red = 25.0;

  /// Text passes WCAG AA at 4.5:1; a little more leaves room for rounding.
  static const _readable = 4.7;

  final Oklch _brand;
  final Oklch _accent;

  double get _hue => _brand.hue;

  /// Where neighboring hues go: from the warm ones towards pink, from the
  /// others up the wheel, so none of them ends in olive or brown.
  double get _turn => _hue > 340 || _hue < 110 ? -1 : 1;

  /// [chroma] in the brand's hue, or a neighbor [shift] degrees away. A
  /// brand that is nearly grey stays so.
  Color _tone(double lightness, double chroma, [double shift = 0]) => Oklch(
    lightness,
    chroma * _strength(_brand),
    (_hue + shift * _turn) % 360,
  ).toColor();

  static double _strength(Oklch color) => math.min(1, color.chroma / 0.07);

  /// Between the brand's hue and the accent's; the other way round the
  /// wheel where the short way would pass through olive.
  double get _midHue {
    final hue = Oklch.midHue(_hue, _accent.hue);
    return hue > 85 && hue < 145 ? hue + 180 : hue;
  }

  /// One color for the whole wallpaper, where only one fits.
  Color get lightWallpaperColor => _tone(0.85, 0.075, 14);
  Color get darkWallpaperColor => _tone(0.2, 0.05, 14);

  TinodeWallpaper get lightWallpaper => TinodeWallpaper(
    base: _tone(0.835, 0.085),
    topRight: _tone(0.875, 0.09, 32),
    left: _tone(0.79, 0.105, -14),
    bottomRight: Oklch(0.89, 0.09 * _strength(_accent), _accent.hue).toColor(),
    bottomRightEdge: Oklch(
      0.86,
      0.09 * math.min(_strength(_brand), _strength(_accent)),
      _midHue,
    ).toColor(),
    doodles: _tone(0.4, 0.13).withValues(alpha: 0.15),
  );

  TinodeWallpaper get darkWallpaper {
    final bottom = _tone(0.28, 0.09, 45);
    return TinodeWallpaper(
      base: _tone(0.165, 0.035),
      topRight: _tone(0.31, 0.11, 28),
      left: _tone(0.25, 0.08, -18),
      bottomRight: bottom,
      bottomRightEdge: bottom.withValues(alpha: 0.5),
      doodles: _tone(0.85, 0.08).withValues(alpha: 0.1),
    );
  }

  /// The user's own bubbles in light mode.
  Color get lightOwnBubble => _tone(0.915, 0.075);

  /// Others' bubbles in dark mode; white in light mode.
  Color get darkPeerBubble => _tone(0.285, 0.022);

  /// The unplayed part of a waveform.
  Color get lightWaveOff => _tone(0.82, 0.05);
  Color get darkWaveOff => _tone(0.5, 0.05);

  /// Behind the date, under white text.
  Color get lightDateChip => _tone(0.42, 0.11).withValues(alpha: 0.72);
  Color get darkDateChip => _tone(0.36, 0.07).withValues(alpha: 0.78);

  /// The soft edge under a bubble.
  Color get lightBubbleShadow => _tone(0.35, 0.09).withValues(alpha: 0.2);
  static const darkBubbleShadow = Color(0x47000000);

  /// The play button and played bars on others' bubbles, under a white
  /// icon.
  Color get peerAccent {
    var lightness = 0.56;
    Color color;
    do {
      color = _tone(lightness, 0.22);
      lightness -= 0.005;
    } while (contrast(const Color(0xFFFFFFFF), color) < _readable);
    return color;
  }

  /// The time and ticks on [bubble], in the brand's hue.
  Color metaOn(Color bubble) => _readableOn(bubble, 0.13, _hue, 5);

  /// [text] on a strong [bubble], stepped back at 85 %, or as much less as
  /// a bright bubble needs for it to still read.
  static Color fadedOn(Color bubble, Color text) {
    for (var alpha = 85; alpha < 100; alpha++) {
      final faded = text.withValues(alpha: alpha / 100);
      if (contrast(Color.alphaBlend(faded, bubble), bubble) >= _readable) {
        return faded;
      }
    }
    return text;
  }

  /// What failed, on [bubble]: red, or white on a strong color, where red
  /// can't be read.
  static Color failedOn(Color bubble) {
    final Oklch(:lightness, :chroma) = Oklch.of(bubble);
    return lightness < 0.6 && chroma > 0.06
        ? const Color(0xFFFFFFFF)
        : _readableOn(bubble, 0.2, _red, _readable);
  }

  /// The color of [hue] nearest to [background] that still reads on it.
  static Color _readableOn(
    Color background,
    double chroma,
    double hue,
    double ratio,
  ) {
    final onDark = background.computeLuminance() < 0.18;
    for (var step = 0; step <= 160; step++) {
      final lightness = onDark ? 0.2 + step * 0.005 : 1 - step * 0.005;
      final color = Oklch(lightness, chroma, hue).toColor();
      if (contrast(color, background) >= ratio) {
        return color;
      }
    }
    return onDark ? const Color(0xFFFFFFFF) : ChatNeutrals.light.text;
  }

  /// The WCAG contrast ratio between [a] and [b], both opaque.
  static double contrast(Color a, Color b) {
    final (x, y) = (a.computeLuminance(), b.computeLuminance());
    return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
  }
}
