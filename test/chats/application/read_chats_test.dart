import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/read_chats.dart';
import 'package:tinode_flutter_chat/src/session/application/background_policy.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

void main() {
  late FakeTinodeSession session;
  late ProviderContainer container;
  late List<String> read;

  setUp(() async {
    session = FakeTinodeSession(
      chats: [
        chat(bob, lastSeq: 2, read: 1, lastMessageAt: at(2)),
        chat(carol, lastSeq: 2, read: 1, lastMessageAt: at(2)),
        chat(friends, lastMessageAt: at(1)),
      ],
      histories: {
        bob: [message(bob, 1), message(bob, 2)],
      },
    );
    read = [];
    container = await loggedInContainer(session)
      ..read(readChatsProvider).listen(read.add);
    await settle();
  });

  void pres(PresenceEvent event, String topic, {int? seq}) =>
      session.emitPresence(
        PresMessage(topic: 'me', event: event, source: topic, seq: seq),
      );

  test('a chat read elsewhere, or gone', () async {
    pres(PresenceEvent.read, bob, seq: 2);
    pres(PresenceEvent.gone, carol);
    pres(PresenceEvent.message, friends, seq: 1);
    await settle();
    expect(read, [bob, carol]);
  });

  test('a chat opened here, also with nothing unread', () async {
    container
      ..listen(chatControllerProvider(bob), (_, _) {})
      ..listen(chatControllerProvider(friends), (_, _) {});
    await settle();
    await settle();
    expect(read.toSet(), {bob, friends});
  });

  test('a chat open while the app was hidden, once it is shown', () async {
    container.listen(chatControllerProvider(bob), (_, _) {});
    await settle();
    final policy = container.read(backgroundPolicyProvider.notifier)..hidden();
    read.clear();
    session.emitMessage(message(bob, 3));
    await settle();
    expect(read, isEmpty);

    policy.shown();
    await settle();
    expect(read.toSet(), {bob});
  });

  test('loading the list again tells of none', () async {
    container.read(chatListControllerProvider.notifier).reload();
    container.read(chatListControllerProvider);
    await settle();
    await settle();
    expect(read, isEmpty);
  });
}
