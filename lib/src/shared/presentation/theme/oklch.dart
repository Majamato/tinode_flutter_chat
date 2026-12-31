import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// A color by lightness (0 to 1), chroma (0 is grey) and hue (degrees), in
/// OKLCH, where equal steps look equal: every palette's wallpaper and
/// bubbles come out as light and as colorful as the next one's, whatever
/// the brand's hue.
@immutable
final class Oklch {
  const Oklch(this.lightness, this.chroma, this.hue);

  /// [color] in OKLCH, its alpha left out.
  factory Oklch.of(Color color) {
    final (r, g, b) = (_linear(color.r), _linear(color.g), _linear(color.b));
    final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    final x = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s;
    final y = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
    return Oklch(
      0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
      math.sqrt(x * x + y * y),
      math.atan2(y, x) * 180 / math.pi % 360,
    );
  }

  final double lightness;
  final double chroma;
  final double hue;

  /// The color, with less chroma where the screen can't show as much.
  Color toColor() {
    for (var c = chroma; c > 0; c -= 0.002) {
      final (r, g, b) = _toLinear(lightness, c, hue);
      if ([r, g, b].every((v) => v >= -0.0001 && v <= 1.0001)) {
        return _encode(r, g, b);
      }
    }
    final (r, g, b) = _toLinear(lightness, 0, hue);
    return _encode(r, g, b);
  }

  /// The hue halfway from [a] to [b], the short way round.
  static double midHue(double a, double b) =>
      (a + ((b - a + 180) % 360 - 180) / 2) % 360;

  static (double, double, double) _toLinear(
    double lightness,
    double c,
    double h,
  ) {
    final a = c * math.cos(h * math.pi / 180);
    final b = c * math.sin(h * math.pi / 180);
    final l = _cube(lightness + 0.3963377774 * a + 0.2158037573 * b);
    final m = _cube(lightness - 0.1055613458 * a - 0.0638541728 * b);
    final s = _cube(lightness - 0.0894841775 * a - 1.291485548 * b);
    return (
      4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
      -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
      -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s,
    );
  }

  static Color _encode(double r, double g, double b) => Color.fromARGB(
    0xFF,
    (_gamma(r) * 255).round(),
    (_gamma(g) * 255).round(),
    (_gamma(b) * 255).round(),
  );

  static double _linear(double v) =>
      v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

  static double _gamma(double v) {
    final c = v.clamp(0.0, 1.0);
    return c <= 0.0031308
        ? 12.92 * c
        : 1.055 * math.pow(c, 1 / 2.4).toDouble() - 0.055;
  }

  static double _cube(double v) => v * v * v;

  static double _cbrt(double v) => math.pow(v, 1 / 3).toDouble();
}
