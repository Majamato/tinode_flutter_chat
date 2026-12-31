import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/attachments/presentation/attachment_error_message.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/edit_group_controller.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_info/save_group_button.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_avatar.dart';
import 'package:tinode_flutter_chat/src/new_chat/application/new_group_photo_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/presentation/group_card.dart';
import 'package:tinode_flutter_chat/src/new_chat/presentation/group_photo_button.dart';
import 'package:tinode_flutter_chat/src/shared/domain/tinode_screen.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/glass_scaffold.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/notice/chat_notices.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/tinode_app_bar.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/tinode_back_button.dart';

/// Changes a group's photo and name, on the card that a new group has.
/// Nothing changes until Save, which goes back to the group's info. Shows a
/// notice when the photo could not be picked or the group not saved.
class EditGroupScreen extends ConsumerStatefulWidget {
  const EditGroupScreen({required this.topic, super.key});

  /// Pushes the screen for the group named [topic] over its info.
  static Future<void> open(BuildContext context, String topic) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => EditGroupScreen(topic: topic)),
      );

  final String topic;

  @override
  ConsumerState<EditGroupScreen> createState() => _EditGroupScreenState();
}

class _EditGroupScreenState extends ConsumerState<EditGroupScreen> {
  /// The name the group had when the screen opened.
  late final String _before;
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _before = ref.read(chatSummaryProvider(widget.topic))?.title ?? '';
    _name = TextEditingController(text: _before);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    final photo = ref.read(newGroupPhotoControllerProvider).value?.file;
    final unchanged = photo == null && _name.text.trim() == _before;
    final done =
        unchanged ||
        await ref
            .read(editGroupControllerProvider(widget.topic).notifier)
            .save(name: _name.text, photo: photo);
    // The user may have gone back meanwhile.
    if (done && (route?.isCurrent ?? false)) {
      navigator.pop();
    }
  }

  void _showFailure(Object error) => ChatNotices.of(
    context,
  ).failure(attachmentErrorMessage(TinodeChatStrings.of(context), error));

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(editGroupControllerProvider(widget.topic), (_, next) {
        if (next case AsyncError(:final error) when !next.isLoading) {
          _showFailure(error);
        }
      })
      ..listen(newGroupPhotoControllerProvider, (_, next) {
        if (next case AsyncError(:final error) when !next.isLoading) {
          _showFailure(error);
        }
      });
    final page = TinodeChatTheme.of(context).pageColor;
    return GlassScaffold(
      screen: TinodeEditGroupScreen(widget.topic),
      backgroundColor: page,
      appBar: TinodeAppBar(
        title: Text(TinodeChatStrings.of(context).editGroup),
        leading: const TinodeBackButton(),
        actions: [
          SaveGroupButton(topic: widget.topic, name: _name, onSave: _save),
        ],
        fadeColor: page,
      ),
      body: _Form(topic: widget.topic, name: _name),
    );
  }
}

/// The card, inside the scaffold's body, where `MediaQuery` holds the bars'
/// heights. Watches nothing.
class _Form extends StatelessWidget {
  const _Form({required this.topic, required this.name});

  final String topic;
  final TextEditingController name;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        padding.left + 16,
        padding.top + 16,
        padding.right + 16,
        padding.bottom + 24,
      ),
      children: [
        GroupCard(
          name: name,
          currentPhoto: ChatAvatar(
            topic: topic,
            radius: GroupPhotoButton.size / 2,
          ),
        ),
      ],
    );
  }
}
