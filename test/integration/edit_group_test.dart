@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/app/application/tinode_container.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/edit_group_controller.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/session/application/session_controller.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_credentials.dart';

import '../support/fake_attachment_picker.dart';

// Runs against ../tinode-tests (sample users alice and bob):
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
  test("the owner's new name and photo reach both sides; a member's are "
      'refused', () async {
    final (alice, _) = await loginAs('alice');
    final (bob, bobId) = await loginAs('bob');
    final session = alice.read(activeSessionProvider)!;
    final group = await session.createGroup(
      public: const Profile(name: 'Before', note: 'Kept'),
    );
    addTearDown(() => session.deleteChat(group));
    await session.addMember(group, bobId);
    for (final container in [alice, bob]) {
      container
        ..listen(chatControllerProvider(group), (_, _) {})
        ..listen(editGroupControllerProvider(group), (_, _) {})
        ..read(chatListControllerProvider.notifier).refreshChat(group);
    }
    await session.detach(group);
    String? title(ProviderContainer c) =>
        c.read(chatSummaryProvider(group))?.title;
    await eventually(
      'the group on both sides',
      () => title(alice) == 'Before' && title(bob) == 'Before',
    );
    await eventually(
      'bob attached',
      () => bob.read(activeSessionProvider)!.isAttached(group),
    );
    expect(alice.read(canEditGroupProvider(group)), isTrue);
    expect(bob.read(canEditGroupProvider(group)), isFalse);

    final saved = await alice
        .read(editGroupControllerProvider(group).notifier)
        .save(
          name: 'After',
          photo: pickedFile(
            'dot.png',
            pngBytes,
            mimeType: 'image/png',
            isImage: true,
          ),
        );
    expect(alice.read(editGroupControllerProvider(group)).error, isNull);
    expect(saved, isTrue);
    await eventually(
      'the new name on both sides',
      () => title(alice) == 'After' && title(bob) == 'After',
    );
    for (final container in [alice, bob]) {
      expect(container.read(chatSummaryProvider(group))?.photo?.ref, isNotNull);
    }
    expect((await session.description(group))?.public?.note, 'Kept');

    // Saving what the server has already is fine.
    expect(
      await alice
          .read(editGroupControllerProvider(group).notifier)
          .save(name: 'After'),
      isTrue,
    );

    expect(
      await bob
          .read(editGroupControllerProvider(group).notifier)
          .save(name: 'Mine'),
      isFalse,
    );
    expect(
      bob.read(editGroupControllerProvider(group)).error,
      isA<ServerException>(),
    );
    expect((await session.description(group))?.public?.name, 'After');
  });
}
