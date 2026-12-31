import 'package:flutter/widgets.dart';

/// The fade behind floating bars: [color] solid from the screen's [edge]
/// across the [solid] fraction of its height, then easing to clear where
/// the content shows. It only paints, and never takes a touch: the bar it
/// sits behind blocks the touches on its own area, while the fade may ease
/// out past it over content that stays tappable. A clear [color] paints
/// nothing. Watches nothing.
class EdgeFade extends StatelessWidget {
  const EdgeFade({
    required this.color,
    required this.edge,
    this.solid = 0,
    super.key,
  }) : assert(solid >= 0 && solid < 1, 'solid is a fraction below 1');

  final Color color;

  /// [VerticalDirection.up] for the top of the screen, down for the
  /// bottom.
  final VerticalDirection edge;

  /// How much of the fade, from the edge, is fully [color].
  final double solid;

  /// The opacity from the edge in, and where each step sits past the solid
  /// part: eased, so the fade has no visible edge where it starts.
  static const _steps = [(1.0, 0.0), (0.85, 0.35), (0.45, 0.7), (0.0, 1.0)];

  /// The opacities of a fade and their stops, from the edge in.
  static (List<double>, List<double>) ramp(double solid) => (
    [1, for (final (opacity, _) in _steps) opacity],
    [0, for (final (_, at) in _steps) solid + (1 - solid) * at],
  );

  @override
  Widget build(BuildContext context) {
    final top = edge == VerticalDirection.up;
    if (color.a == 0) {
      return const SizedBox.expand();
    }
    final (opacities, stops) = ramp(solid);
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: top ? Alignment.topCenter : Alignment.bottomCenter,
            end: top ? Alignment.bottomCenter : Alignment.topCenter,
            colors: [
              for (final opacity in opacities)
                opacity == 1 ? color : color.withValues(alpha: opacity),
            ],
            stops: stops,
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}
