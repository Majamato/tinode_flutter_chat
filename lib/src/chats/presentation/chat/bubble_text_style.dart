import 'package:flutter/material.dart';

/// The text of a message or a caption, in [color]: the theme's `bodyLarge`,
/// set a little tighter so short messages keep their shape.
TextStyle? bubbleTextStyle(BuildContext context, Color color) => Theme.of(
  context,
).textTheme.bodyLarge?.copyWith(color: color, letterSpacing: -0.16);
