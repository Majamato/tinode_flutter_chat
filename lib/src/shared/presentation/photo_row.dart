import 'package:flutter/material.dart';

/// The layout of a row of the chat list and of the calls history, so that
/// both look the same: a big photo; the title and the time; under them the
/// subtitle and a badge; then an action for the whole row. The divider runs
/// under the text only.
///
/// Only places what it is given, and watches nothing.
class PhotoRow extends StatelessWidget {
  const PhotoRow({
    required this.photo,
    required this.title,
    required this.time,
    required this.subtitle,
    this.badge,
    this.action,
    this.lineGap = 3,
    super.key,
  });

  static const height = 76.0;
  static const photoRadius = 28.0;

  /// A circle of [photoRadius].
  final Widget photo;

  final Widget title;

  /// At the end of the title's line.
  final Widget time;

  final Widget subtitle;

  /// At the end of the subtitle's line.
  final Widget? badge;

  /// After both lines: an [IconButton], whose own padding brings its icon
  /// to where the text of a row without one ends.
  final Widget? action;

  /// Between the two lines.
  final double lineGap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = this.badge;
    final action = this.action;
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 16),
        child: Row(
          children: [
            photo,
            const SizedBox(width: 12),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: action == null ? 16 : 4,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: DefaultTextStyle.merge(
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontSize: 16),
                                    child: title,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                time,
                              ],
                            ),
                            SizedBox(height: lineGap),
                            Row(
                              children: [
                                Expanded(child: subtitle),
                                if (badge != null) ...[
                                  const SizedBox(width: 8),
                                  badge,
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      ?action,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
