import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/glass_surface.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// Takes the composer's place where the user can only read: a centred
/// glass pill saying so, or that they are no longer in the group
/// ([formerGroup]).
class ReadOnlyNotice extends StatelessWidget {
  const ReadOnlyNotice({this.formerGroup = false, super.key});

  final bool formerGroup;

  @override
  Widget build(BuildContext context) {
    final strings = TinodeChatStrings.of(context);
    // As tall as the pill: the bar's height is the room under the messages.
    return Center(
      heightFactor: 1,
      child: GlassSurface(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Text(
            formerGroup ? strings.formerGroup : strings.readOnly,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ),
    );
  }
}
