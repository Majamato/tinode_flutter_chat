import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_members_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/application/new_group_members_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/domain/search_result.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

part 'add_to_group_controller.g.dart';

/// Adding the picked people to the group [topic], which must be attached:
/// loading while the server adds them, an error when it did not add them
/// all. Needs the link.
@riverpod
class AddToGroupController extends _$AddToGroupController {
  @override
  AsyncValue<void> build(String topic) => const AsyncData(null);

  /// Adds the people picked in [NewGroupMembersController] and returns
  /// whether all of them are in. Those added are unpicked, so who could not
  /// be added stays picked to try again.
  Future<bool> addPicked() async {
    final picked = ref.read(newGroupMembersControllerProvider).members;
    if (picked.isEmpty || state.isLoading) {
      return false;
    }
    state = const AsyncLoading();
    // It goes on when its screen closes, and the group then shows them.
    final alive = ref.keepAlive();
    final result = await AsyncValue.guard(() async {
      final session = ref.read(activeSessionProvider);
      if (session == null) {
        throw const ConnectionLostException();
      }
      final failures = await Future.wait([
        for (final person in picked)
          session
              .addMember(topic, person.topic)
              .then<(Object, StackTrace)?>(
                (_) => null,
                onError: (Object e, StackTrace s) => switch (e) {
                  // Someone else added them meanwhile.
                  ServerException(code: 304) => null,
                  _ => (e, s),
                },
              ),
      ]);
      final added = [
        for (final (i, person) in picked.indexed)
          if (failures[i] == null) person,
      ];
      if (added.isNotEmpty && ref.mounted) {
        _unpick(added);
        await ref.read(chatMembersControllerProvider(topic).notifier).sync();
      }
      if (failures.nonNulls.firstOrNull case (final error, final stack)) {
        Error.throwWithStackTrace(error, stack);
      }
    });
    alive.close();
    if (ref.mounted) {
      state = result;
    }
    return !result.hasError;
  }

  void _unpick(List<SearchResult> people) {
    final picks = ref.read(newGroupMembersControllerProvider.notifier);
    for (final person in people) {
      if (ref.read(newGroupMembersControllerProvider).has(person.topic)) {
        picks.toggle(person);
      }
    }
  }
}

/// Whether the user may add members to the group.
@riverpod
bool canAddToGroup(Ref ref, String topic) => ref.watch(
  chatSummaryProvider(topic).select((chat) => chat?.canAddMembers ?? false),
);

/// Whether [userId] is in the group already, so they can't be picked.
@riverpod
bool isInGroup(Ref ref, String topic, String userId) => ref.watch(
  chatMembersControllerProvider(
    topic,
  ).select((members) => members[userId] != null),
);
