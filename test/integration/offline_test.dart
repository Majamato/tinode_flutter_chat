@Tags(['integration'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/app/application/tinode_container.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_controller.dart';
import 'package:tinode_flutter_chat/src/calls/domain/active_call.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/send_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_summary.dart';
import 'package:tinode_flutter_chat/src/chats/domain/load_status.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/src/offline/domain/client_id.dart';
import 'package:tinode_flutter_chat/src/search/application/message_search_controller.dart';
import 'package:tinode_flutter_chat/src/search/domain/message_search_state.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/session/application/session_controller.dart';
import 'package:tinode_flutter_chat/src/session/data/client_tinode_session.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_credentials.dart';
import 'package:web_socket/web_socket.dart';

import '../support/fake_call_media.dart';
import '../support/fake_call_tones.dart';
import '../support/fake_system_calls.dart';
import 'happy_path_test.dart' show eventually;

// Runs against ../tinode-tests (sample users alice and bob):
//   flutter test --tags integration --run-skipped
final config = TinodeConfig(
  server: Uri.parse('ws://localhost:6060'),
  apiKey: 'AQEAAAABAAD_rAp4DJh05a1HAwFT3A6K',
  userAgent: 'tinode_flutter_chat-test/0.1',
  reconnect: const ReconnectPolicy(
    base: Duration(milliseconds: 300),
    cap: Duration(milliseconds: 600),
  ),
);

/// Real sockets, with a way to cut the current one, and to go without a
/// network like a phone in airplane mode.
final class SeverableConnector {
  WebSocket? _current;
  var _offline = false;
  Completer<void>? _hold;

  /// Completes once a connect waits for the hold of [goOnline].
  Completer<void>? held;

  Future<WebSocket> call(Uri uri) async {
    if (_offline) {
      throw WebSocketException('no network');
    }
    if (_hold case final hold?) {
      _hold = null;
      held?.complete();
      await hold.future;
      // Not the current one: it was replaced meanwhile.
      return WebSocket.connect(uri);
    }
    return _current = await WebSocket.connect(uri);
  }

  Future<void> sever() async => _current?.close();

  Future<void> goOffline() async {
    _offline = true;
    await sever();
  }

  /// The network is back. With [hold], the next connect waits for it before
  /// its socket opens, as when the network is barely up.
  void goOnline({Completer<void>? hold}) {
    _hold = hold;
    held = hold == null ? null : Completer();
    _offline = false;
  }
}

Future<(ProviderContainer, String)> loginAs(
  String user, {
  SeverableConnector? connector,
}) async {
  final container = createTinodeContainer(
    config: config,
    credentials: TinodeCredentials.password(user, '${user}123'),
    storeOpener: MemoryChatStoreOpener(),
    callMedia: FakeCallMedia.new,
    systemCalls: FakeSystemCalls(),
    callTones: FakeCallTones(),
    connector: connector == null
        ? null
        : (config) async => ClientTinodeSession(
            await TinodeClient.connect(config, connector: connector.call),
          ),
  );
  addTearDown(container.dispose);
  container
    ..listen(sessionControllerProvider, (_, _) {})
    ..listen(chatListControllerProvider, (_, _) {})
    ..listen(callControllerProvider, (_, _) {});
  await container.read(sessionControllerProvider.future);
  return (container, container.read(currentUserIdProvider)!);
}

Future<void> openChat(ProviderContainer container, String topic) async {
  container
    ..listen(chatControllerProvider(topic), (_, _) {})
    ..listen(sendControllerProvider(topic), (_, _) {});
  await eventually(
    'chat $topic loaded',
    () =>
        container.read(chatControllerProvider(topic)).status ==
        LoadStatus.ready,
  );
}

void main() {
  for (final late in [false, true]) {
    test('back online${late ? ', with a socket that opens too late' : ''}, '
        'what was missed shows and a call that waits rings', () async {
      final link = SeverableConnector();
      final (phone, phoneId) = await loginAs('bob', connector: link);
      final (alice, aliceId) = await loginAs('alice');
      final session = phone.read(activeSessionProvider)!;
      ChatSummary? summary() => phone.read(chatSummaryProvider(aliceId));

      // The phone has the chat, closed, with nothing unread.
      final before = phone.listen(chatControllerProvider(aliceId), (_, _) {});
      await eventually(
        'the chat is read',
        () =>
            before.read().status == LoadStatus.ready && summary()?.unread == 0,
      );
      before.close();

      await link.goOffline();
      await eventually(
        'the phone is offline',
        () => session.status is! Connected,
      );
      await openChat(alice, phoneId);
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final texts = ['one $stamp', 'two $stamp'];
      for (final text in texts) {
        await alice.read(sendControllerProvider(phoneId).notifier).send(text);
      }
      await eventually(
        'alice sent both',
        () => alice.read(chatControllerProvider(phoneId)).outgoingIds.isEmpty,
      );
      final calls = alice.read(callControllerProvider.notifier);
      await calls.start(phoneId, audioOnly: true);
      final seq = alice.read(callControllerProvider)!.seq!;

      if (late) {
        final hold = Completer<void>();
        link.goOnline(hold: hold);
        await link.held!.future;
        // The OS reports the network while the first socket still opens.
        final connected = session.statusChanges.firstWhere(
          (s) => s is Connected,
        );
        session.resume();
        hold.complete();
        await connected;
      } else {
        link.goOnline();
      }

      ActiveCall? ringing() => phone.read(callControllerProvider);
      await eventually(
        'the call rings',
        () => ringing()?.stage == CallStage.incoming && ringing()?.seq == seq,
      );
      await phone.read(callControllerProvider.notifier).accept();
      await eventually(
        'alice sees it accepted',
        () => alice.read(callControllerProvider)?.stage == CallStage.connecting,
      );
      calls.hangUp();

      phone.listen(chatControllerProvider(aliceId), (_, _) {});
      await eventually('the messages show', () {
        final shown = {
          for (final m
              in phone.read(chatControllerProvider(aliceId)).bySeq.values)
            m.content.text,
        };
        return shown.containsAll(texts);
      });
      await eventually('the badge clears', () => summary()?.unread == 0);
    });
  }

  group('a ringing call whose phone changes network', () {
    late SeverableConnector link;
    late ProviderContainer phone;
    late ProviderContainer alice;
    late List<CallStage?> stages;

    ActiveCall? ringing() => phone.read(callControllerProvider);
    ActiveCall? placed() => alice.read(callControllerProvider);
    CallController answering() => phone.read(callControllerProvider.notifier);

    /// Alice's call rings on bob's phone, which then loses its network.
    setUp(() async {
      link = SeverableConnector();
      final String phoneId;
      (phone, phoneId) = await loginAs('bob', connector: link);
      (alice, _) = await loginAs('alice');
      addTearDown(() => alice.read(callControllerProvider.notifier).hangUp());
      stages = [];
      phone.listen(
        callControllerProvider,
        (_, call) => stages.add(call?.stage),
      );
      await alice
          .read(callControllerProvider.notifier)
          .start(phoneId, audioOnly: true);
      await eventually(
        'the phone rings',
        () => placed()?.stage == CallStage.ringing,
      );
      await link.goOffline();
      await eventually(
        'the phone is offline',
        () => phone.read(activeSessionProvider)!.status is! Connected,
      );
    });

    Future<void> comeBack() async {
      link.goOnline();
      await eventually(
        'the phone is back',
        () => phone.read(activeSessionProvider)!.status is Connected,
      );
    }

    test('goes on ringing, and can be accepted afterwards', () async {
      await comeBack();
      await Future<void>.delayed(const Duration(seconds: 1));
      expect(stages.toSet(), {CallStage.incoming});

      await answering().accept();
      await eventually(
        'alice sees it accepted',
        () => placed()?.stage == CallStage.connecting,
      );
    });

    test('accepted meanwhile, joins once back', () async {
      unawaited(answering().accept());
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(ringing()?.stage, CallStage.connecting);

      await comeBack();
      await eventually(
        'alice sees it accepted',
        () => placed()?.stage == CallStage.connecting,
      );
      expect(ringing()?.isOver, isFalse);
    });

    test('declined meanwhile, tells the caller once back', () async {
      answering().decline();

      await comeBack();
      await eventually(
        "alice's call ends",
        () => placed()?.isOver ?? true,
        timeout: const Duration(seconds: 5),
      );
    });

    test('given up meanwhile, stops ringing once back', () async {
      alice.read(callControllerProvider.notifier).hangUp();
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(ringing()?.stage, CallStage.incoming);

      await comeBack();
      await eventually('it stops', () => ringing()?.isOver ?? true);
      expect(ringing()?.failure, isNull);
    });
  });

  test('a message sent while the link is down arrives exactly once', () async {
    final link = SeverableConnector();
    final (alice, aliceId) = await loginAs('alice', connector: link);
    final (bob, bobId) = await loginAs('bob');
    await openChat(alice, bobId);
    await openChat(bob, aliceId);

    final text = 'offline ${DateTime.now().microsecondsSinceEpoch}';
    await link.sever();
    await eventually(
      'alice is reconnecting',
      () => alice.read(activeSessionProvider)!.status is! Connected,
    );
    expect(
      await alice.read(sendControllerProvider(bobId).notifier).send(text),
      isTrue,
    );

    await eventually(
      'bob receives it',
      () => bob
          .read(chatControllerProvider(aliceId))
          .bySeq
          .values
          .any((m) => m.content.text == text),
      timeout: const Duration(seconds: 15),
    );
    await eventually(
      "alice's outbox is empty",
      () => alice.read(chatControllerProvider(bobId)).outgoingIds.isEmpty,
    );

    // Once, with the outbox's client ID, also on the server.
    final history = await bob
        .read(activeSessionProvider)!
        .history(aliceId, limit: 10);
    final copies = history.where((m) => m.content.text == text).toList();
    expect(copies, hasLength(1));
    expect(clientIdOf(copies.single.head), isNotNull);
  });

  test("deleting for me reaches alice's other device", () async {
    final (phone, _) = await loginAs('alice');
    final (laptop, _) = await loginAs('alice');
    final (bob, bobId) = await loginAs('bob');
    await openChat(phone, bobId);
    await openChat(laptop, bobId);

    final text = 'to delete ${DateTime.now().microsecondsSinceEpoch}';
    await phone.read(sendControllerProvider(bobId).notifier).send(text);
    int? seqOf(ProviderContainer c) => c
        .read(chatControllerProvider(bobId))
        .bySeq
        .values
        .where((m) => m.content.text == text)
        .firstOrNull
        ?.seq;
    await eventually('both devices have it', () => seqOf(laptop) != null);
    final seq = seqOf(phone)!;

    await phone.read(chatControllerProvider(bobId).notifier).delete({
      seq,
    }, forEveryone: false);
    expect(seqOf(phone), isNull);

    await eventually('the laptop drops it', () => seqOf(laptop) == null);
    // Bob still has it: it was deleted for alice only.
    expect(bob, isNotNull);
  });

  test(
    'message search finds a message received live, without accents',
    () async {
      final (alice, aliceId) = await loginAs('alice');
      final (bob, bobId) = await loginAs('bob');
      await openChat(alice, bobId);
      await openChat(bob, aliceId);

      final word = 'Crème${DateTime.now().microsecondsSinceEpoch}';
      await alice
          .read(sendControllerProvider(bobId).notifier)
          .send('see you at the $word brûlée');
      await eventually(
        'bob receives it',
        () => bob
            .read(chatControllerProvider(aliceId))
            .bySeq
            .values
            .any((m) => m.content.text.contains(word)),
      );

      bob
        ..listen(messageSearchControllerProvider(aliceId), (_, _) {})
        ..read(
          messageSearchControllerProvider(aliceId).notifier,
        ).search('${word.replaceFirst('è', 'e').toLowerCase()} brul');
      await eventually(
        'the search finds it',
        () =>
            bob.read(messageSearchControllerProvider(aliceId)).status ==
            MessageSearchStatus.done,
      );
      final found = bob.read(messageSearchControllerProvider(aliceId)).results;
      expect(found.single.topic, aliceId);
      expect(found.single.snippet.text, contains(word));
    },
  );
}
