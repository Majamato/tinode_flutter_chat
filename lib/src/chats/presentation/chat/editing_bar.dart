import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/glass_surface.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/chat_icon_size.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/tinode_chat_icons.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';

/// Above the field while a message is edited, on glass of its own: what is
/// happening, the message's [text] before, on one line, and an X that
/// leaves it so ([onCancel]). Watches nothing.
class EditingBar extends StatelessWidget {
  const EditingBar({required this.text, required this.onCancel, super.key});

  final String text;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final icons = TinodeChatIcons.of(context);
    final strings = TinodeChatStrings.of(context);
    final theme = TinodeChatTheme.of(context);
    final texts = Theme.of(context).textTheme;
    return GlassSurface(
      radius: theme.composerRadius,
      child: Row(
        children: [
          const SizedBox(width: 14),
          Icon(icons.edit, size: ChatIconSize.standard, color: theme.iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      strings.editMessage,
                      style: texts.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    text.replaceAll('\n', ' '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: texts.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: onCancel,
            tooltip: strings.cancel,
            icon: Icon(
              icons.close,
              size: ChatIconSize.standard,
              color: theme.iconColor,
            ),
          ),
        ],
      ),
    );
  }
}
