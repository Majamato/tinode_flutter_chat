import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/glass_surface.dart';

/// Takes the composer's place where the user can only read: a centred
/// glass pill saying why ([message]).
class ReadOnlyNotice extends StatelessWidget {
  const ReadOnlyNotice({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    // As tall as the pill: the bar's height is the room under the messages.
    return Center(
      heightFactor: 1,
      child: GlassSurface(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ),
    );
  }
}
