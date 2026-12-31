import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/new_chat/presentation/group_photo_button.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/chat_icon_size.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/tinode_chat_icons.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';

/// A group's photo and [name] on a card, to set them on a new group or
/// change them on one that has [currentPhoto]. Watches nothing.
class GroupCard extends StatelessWidget {
  const GroupCard({
    required this.name,
    this.currentPhoto,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController name;

  /// See [GroupPhotoButton.current].
  final Widget? currentPhoto;

  /// Whether the name takes the focus at once.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final chat = TinodeChatTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: chat.cardColor,
        borderRadius: BorderRadius.circular(chat.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            GroupPhotoButton(current: currentPhoto),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: name,
                autofocus: autofocus,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: TinodeChatStrings.of(context).groupNameField,
                  prefixIcon: Icon(
                    TinodeChatIcons.of(context).editName,
                    size: ChatIconSize.label,
                    color: chat.iconPassiveColor,
                  ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
