import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/new_chat/application/add_to_group_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/application/new_group_members_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/presentation/step_button.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/failure_message.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/notice/chat_notices.dart';

/// Adds the picked people to the group [topic], then goes back to its info.
/// When some could not be added it says so and stays, with them still
/// picked. Watches whether anyone is picked, and whether it is adding.
class AddToGroupButton extends ConsumerWidget {
  const AddToGroupButton({required this.topic, super.key});

  final String topic;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    final done = await ref
        .read(addToGroupControllerProvider(topic).notifier)
        .addPicked();
    // The user may have gone back meanwhile.
    if (done && (route?.isCurrent ?? false)) {
      navigator.pop();
    }
  }

  static String _message(TinodeChatStrings strings, Object error) =>
      switch (ChatFailure.of(error)) {
        ChatFailure.rejected => strings.membersNotAdded,
        final failure => failureMessage(strings, failure),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = TinodeChatStrings.of(context);
    ref.listen(addToGroupControllerProvider(topic), (_, next) {
      if (next case AsyncError(:final error) when !next.isLoading) {
        ChatNotices.of(context).failure(_message(strings, error));
      }
    });
    final nobody = ref.watch(
      newGroupMembersControllerProvider.select((m) => m.isEmpty),
    );
    return StepButton(
      label: strings.add,
      busy: ref.watch(
        addToGroupControllerProvider(topic).select((s) => s.isLoading),
      ),
      onPressed: nobody ? null : () => unawaited(_add(context, ref)),
    );
  }
}
