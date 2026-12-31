import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/new_chat/presentation/add_members_list.dart';
import 'package:tinode_flutter_chat/src/new_chat/presentation/add_members_title.dart';
import 'package:tinode_flutter_chat/src/new_chat/presentation/add_to_group_button.dart';
import 'package:tinode_flutter_chat/src/new_chat/presentation/member_find_bar.dart';
import 'package:tinode_flutter_chat/src/shared/domain/tinode_screen.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/glass_scaffold.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/tinode_app_bar.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/tinode_back_button.dart';

/// Picks people to add to the group [topic], as for a new group, with those
/// already in it marked so. Watches nothing.
class AddToGroupScreen extends StatelessWidget {
  const AddToGroupScreen({required this.topic, super.key});

  /// Pushes the screen for the group named [topic] over its info.
  static Future<void> open(BuildContext context, String topic) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => AddToGroupScreen(topic: topic)),
      );

  final String topic;

  @override
  Widget build(BuildContext context) {
    final page = TinodeChatTheme.of(context).pageColor;
    return GlassScaffold(
      screen: TinodeAddToGroupScreen(topic),
      backgroundColor: page,
      appBar: TinodeAppBar(
        leading: const TinodeBackButton(),
        title: const AddMembersTitle(),
        actions: [AddToGroupButton(topic: topic)],
        bottom: const MemberFindBar(),
        fadeColor: page,
      ),
      body: AddMembersList(group: topic),
    );
  }
}
