import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/edge_fade.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';

/// What the chat's bars fade in behind them: a flat wallpaper's color, or
/// nothing over a drawn one, where a single color would show as a band and
/// [WallpaperFade] does the fading.
Color wallpaperFadeColor(TinodeChatTheme theme) =>
    theme.wallpaper == null ? theme.wallpaperColor : Colors.transparent;

/// The messages ([child]), fading out under the chat's bars so the drawn
/// wallpaper shows there untouched: gone under the status bar and at the
/// screen's bottom edge, whole again where the bars end. Over a flat
/// wallpaper it does nothing, as the bars fade in its color. Goes in the
/// body of the chat's `Scaffold`, whose padding is the bars' heights.
class WallpaperFade extends StatelessWidget {
  const WallpaperFade({
    required this.statusBar,
    required this.child,
    super.key,
  });

  /// How far the top fade eases out past the bar, as `TinodeAppBar`'s.
  static const _overhang = 16.0;

  /// The height of the status bar, which the `Scaffold` takes out of its
  /// body's `MediaQuery`.
  final double statusBar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (TinodeChatTheme.of(context).wallpaper == null) {
      return child;
    }
    final bars = MediaQuery.paddingOf(context);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => _mask(bounds, bars, statusBar),
      child: child,
    );
  }

  static Shader _mask(Rect bounds, EdgeInsets bars, double statusBar) {
    final height = math.max<double>(bounds.height, 1);
    final top = bars.top + _overhang;
    final (topOpacities, topStops) = EdgeFade.ramp(
      (statusBar / top).clamp(0, 1),
    );
    final (bottomOpacities, bottomStops) = EdgeFade.ramp(0);
    // Never past the middle, as in a very short window.
    double down(double at) => math.min(at * top / height, 0.5);
    double up(double at) => math.max(1 - at * bars.bottom / height, 0.5);
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        for (final opacity in topOpacities) _hidden(opacity),
        for (final opacity in bottomOpacities.reversed) _hidden(opacity),
      ],
      stops: [
        for (final at in topStops) down(at),
        for (final at in bottomStops.reversed) up(at),
      ],
    ).createShader(bounds);
  }

  /// The mask where the fade covers the messages by [opacity].
  static Color _hidden(double opacity) =>
      Colors.black.withValues(alpha: 1 - opacity);
}
