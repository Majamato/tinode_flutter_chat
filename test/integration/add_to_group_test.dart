@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/app/application/tinode_container.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_members_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/application/add_to_group_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/application/new_group_members_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/domain/search_result.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/session/application/session_controller.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_credentials.dart';

// Runs against ../tinode-tests (sample users alice, bob and carol):
//   flutter test --tags integration --run-skipped --concurrency=1
// The group is deleted when the test ends.
final config = TinodeConfig(
  server: Uri.parse('ws://localhost:6060'),
  apiKey: 'AQEAAAABAAD_rAp4DJh05a1HAwFT3A6K',
  userAgent: 'tinode_flutter_chat-test/0.1',
);

Future<(ProviderContainer, String)> loginAs(String user) async {
  final container = createTinodeContainer(
    config: config,
    credentials: TinodeCredentials.password(user, '${user}123'),
    storeOpener: MemoryChatStoreOpener(),
  );
  addTearDown(container.dispose);
  container
    ..listen(sessionControllerProvider, (_, _) {})
    ..listen(chatListControllerProvider, (_, _) {});
  await container.read(sessionControllerProvider.future);
  return (container, container.read(currentUserIdProvider)!);
}

Future<void> eventually(String what, bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out waiting: $what');
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

void main() {
  test('the owner adds bob, and bob, as any member may, adds carol', () async {
    final (alice, _) = await loginAs('alice');
    final (bob, bobId) = await loginAs('bob');
    final (carol, carolId) = await loginAs('carol');
    final session = alice.read(activeSessionProvider)!;
    final group = await session.createGroup(
      public: const Profile(name: 'Adding'),
    );
    addTearDown(() => session.deleteChat(group));

    void open(ProviderContainer container) => container
      ..listen(chatControllerProvider(group), (_, _) {})
      ..listen(newGroupMembersControllerProvider, (_, _) {})
      ..listen(addToGroupControllerProvider(group), (_, _) {});
    Future<bool> add(ProviderContainer by, String id) async {
      by
          .read(newGroupMembersControllerProvider.notifier)
          .toggle(SearchResult(topic: id, kind: TopicKind.direct, title: id));
      final done = await by
          .read(addToGroupControllerProvider(group).notifier)
          .addPicked();
      printOnFailure('${by.read(addToGroupControllerProvider(group)).error}');
      return done;
    }

    bool lists(ProviderContainer c, String id) =>
        c.read(chatMembersControllerProvider(group))[id] != null;

    alice.read(chatListControllerProvider.notifier).refreshChat(group);
    open(alice);
    await session.detach(group);
    await eventually(
      'alice may add',
      () => alice.read(canAddToGroupProvider(group)),
    );

    expect(await add(alice, bobId), isTrue);
    expect(lists(alice, bobId), isTrue);
    await eventually(
      'the group in the list of bob, who may add too',
      () => bob.read(canAddToGroupProvider(group)),
    );
    open(bob);
    await eventually(
      'bob attached',
      () => bob.read(activeSessionProvider)!.isAttached(group),
    );

    expect(await add(bob, carolId), isTrue);
    await eventually(
      'carol on every side',
      () =>
          lists(alice, carolId) &&
          lists(bob, carolId) &&
          carol.read(chatSummaryProvider(group)) != null,
    );

    for (final container in [alice, bob]) {
      expect(
        container.read(chatMembersControllerProvider(group))[carolId]?.name,
        isNotNull,
      );
    }

    // Adding someone who is in already changes nothing.
    expect(await add(alice, carolId), isTrue);
  });
}
