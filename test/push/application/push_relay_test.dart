import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_preview_controller.dart';
import 'package:tinode_flutter_chat/src/push/application/push_relay.dart';
import 'package:tinode_flutter_chat/src/push/data/port_names.dart';
import 'package:tinode_flutter_chat/src/push/data/push_relay_port.dart';
import 'package:tinode_flutter_chat/src/push/domain/tinode_push_names.dart';
import 'package:tinode_flutter_chat/src/session/application/background_policy.dart';
import 'package:tinode_flutter_chat/src/session/application/session_controller.dart';
import 'package:tinode_flutter_chat/src/session/data/tinode_session.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_credentials.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

/// Hands out the app's session first, then [next], if any.
final class _Connections {
  _Connections(this.next);

  FakeTinodeSession? next;

  Future<TinodeSession> call(TinodeConfig config) async {
    final session = next ?? (throw StateError('no link'));
    next = null;
    return session;
  }
}

void main() {
  final server = testConfig.server;
  late FakeTinodeSession session;
  late ProviderContainer container;
  late MemoryPortNames ports;
  late _Connections connections;

  setUp(() async {
    session = FakeTinodeSession(
      chats: [
        chat(bob, name: 'Bob', lastSeq: 1, lastMessageAt: at(1)),
        chat(friends, name: 'Friends', lastSeq: 1, lastMessageAt: at(1)),
      ],
      histories: {
        bob: [message(bob, 1), message(bob, 2)],
        friends: [message(friends, 1), message(friends, 2, from: carol)],
      },
    )..memberLists[friends] = [member(carol, name: 'Carol')];
    ports = MemoryPortNames();
    connections = _Connections(session);
    container = createTestContainer(
      connector: connections.call,
      credentials: TinodeCredentials.token(session.token),
      portNames: ports,
    )..listen(sessionControllerProvider, (_, _) {});
    await container.read(sessionControllerProvider.future);
    container
      ..listen(chatListControllerProvider, (_, _) {})
      ..listen(pushRelayProvider, (_, _) {});
    await settle();
  });

  TinodePush push(Map<String, Object?> data) => TinodePush.tryParse(data)!;

  Future<TinodePushNames?> relay(TinodePush push) =>
      relayToApp(ports, server, push, timeout: const Duration(seconds: 5));

  test("a new message is fetched by the app's session, and named", () async {
    session.calls.clear();

    final names = await relay(
      push({'what': 'msg', 'topic': friends, 'seq': '2', 'xfrom': carol}),
    );

    expect(
      session.calls,
      containsAllInOrder([
        'attach $friends',
        'history $friends',
        'members $friends $carol',
        'markReceived $friends 2',
        'detach $friends',
      ]),
    );
    expect(names, const TinodePushNames(chat: 'Friends', sender: 'Carol'));
  });

  group('a suspended session', () {
    late FakeTinodeSession apart;

    setUp(() {
      apart = connections.next = FakeTinodeSession(
        chats: session.chats,
        histories: session.histories,
      )..memberLists[friends] = session.memberLists[friends]!;
      container.read(backgroundPolicyProvider.notifier).hidden();
      session
        ..emitStatus(const Suspended())
        ..calls.clear();
    });

    test('stays so: the message is fetched apart, without `me`, which would '
        'show the user online', () async {
      container.listen(chatPreviewProvider(friends), (_, _) {});
      final names = await relay(
        push({
          'what': 'msg',
          'topic': friends,
          'seq': '2',
          'xfrom': carol,
          'silent': 'true',
        }),
      );

      expect(names, const TinodePushNames(chat: 'Friends', sender: 'Carol'));
      expect(session.calls, isEmpty);
      expect(
        apart.calls,
        containsAllInOrder([
          'loginToken',
          'attach $friends',
          'history $friends',
          'markReceived $friends 2',
          'close',
        ]),
      );
      expect(apart.calls, isNot(contains('attach me')));
      await settle();
      expect(container.read(chatSummaryProvider(friends))?.unread, 2);
      expect(container.read(chatPreviewProvider(friends))?.seq, 2);
    });

    test('a message marked received already opens no link', () async {
      final message = push({
        'what': 'msg',
        'topic': bob,
        'seq': '2',
        'xfrom': bob,
      });
      await relay(message);
      apart.calls.clear();
      expect((await relay(message))?.chat, 'Bob');
      expect(apart.calls, isEmpty);
    });

    test('a chat left open shows the message once the app is back', () async {
      container.read(backgroundPolicyProvider.notifier).shown();
      session.emitStatus(const Connected());
      container.listen(chatControllerProvider(carol), (_, _) {});
      session.histories[carol] = [message(carol, 1)];
      container.listen(chatControllerProvider(bob), (_, _) {});
      await settle();
      await settle();
      container.read(backgroundPolicyProvider.notifier).hidden();
      session.emitStatus(const Suspended());
      session.histories[bob]!.add(message(bob, 3));

      await relay(
        push({'what': 'msg', 'topic': bob, 'seq': '3', 'xfrom': bob}),
      );
      expect(container.read(chatSummaryProvider(bob))?.unread, 1);

      container.read(backgroundPolicyProvider.notifier).shown();
      await settle();
      await settle();
      expect(container.read(chatControllerProvider(bob)).seqs, [1, 2, 3]);
      expect(container.read(chatSummaryProvider(bob))?.unread, 0);
    });

    test('failing to connect, the push is still named', () async {
      connections.next = null;
      final names = await relay(
        push({'what': 'msg', 'topic': bob, 'seq': '2', 'xfrom': bob}),
      );
      expect(names, const TinodePushNames(chat: 'Bob'));
    });
  });

  group('whether to notify', () {
    Future<bool?> notify(Map<String, Object?> data) async => (await relay(
      push({'what': 'msg', 'topic': bob, 'seq': '2', 'xfrom': bob, ...data}),
    ))?.notify;

    test('a message does, also one the server calls silent', () async {
      expect(await notify({'silent': 'true'}), isTrue);
    });

    test('not in the open chat, unless the app is hidden', () async {
      final open = container.listen(chatControllerProvider(bob), (_, _) {});
      await settle();
      expect(await notify({'seq': '3'}), isFalse);

      container.read(backgroundPolicyProvider.notifier).hidden();
      expect(await notify({'seq': '4'}), isTrue);

      open.close();
      await settle();
      container.read(backgroundPolicyProvider.notifier).shown();
      expect(await notify({'seq': '5'}), isTrue);
    });

    test("not one read already, nor the user's own", () async {
      session.emitPresence(
        const PresMessage(
          topic: 'me',
          event: PresenceEvent.read,
          source: bob,
          seq: 2,
        ),
      );
      expect(await notify({}), isFalse);
      expect(await notify({'seq': '3', 'xfrom': alice}), isFalse);
    });
  });

  test('a read push marks the chat read in the list', () async {
    session.chats[0] = chat(bob, name: 'Bob', lastSeq: 3, lastMessageAt: at(3));
    container.read(chatListControllerProvider.notifier).refresh();
    await settle();
    expect(container.read(chatSummaryProvider(bob))?.hasNews, isTrue);

    await relay(push({'what': 'read', 'topic': bob, 'seq': '3'}));

    expect(container.read(chatSummaryProvider(bob))?.hasNews, isFalse);
    expect(session.calls, isNot(contains(startsWith('markRead'))));
  });

  test('logged out, the app takes no pushes', () async {
    expect(ports.lookup(pushRelayName(server)), isNotNull);

    container.dispose();

    expect(ports.lookup(pushRelayName(server)), isNull);
    expect(
      await relay(push({'what': 'msg', 'topic': bob, 'seq': '2'})),
      isNull,
    );
  });
}
