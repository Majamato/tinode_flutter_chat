import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/offline/data/cached_tinode_session.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_database.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store.dart';
import 'package:tinode_flutter_chat/src/offline/domain/chat_end.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';

// What the fake answers here is what Tinode 0.25.5 does; see
// test/integration/deleted_account_test.dart.
void main() {
  late FakeTinodeSession remote;
  late ChatStore store;
  late CachedTinodeSession session;
  late List<ChatEnd> ends;

  setUp(() async {
    remote = FakeTinodeSession(
      chats: [
        chat(bob, name: 'Bob', lastSeq: 2, read: 1, lastMessageAt: at(2)),
        chat(friends, name: 'Friends', lastSeq: 1, lastMessageAt: at(1)),
      ],
      histories: {
        bob: [message(bob, 1), message(bob, 2)],
        friends: [message(friends, 1)],
      },
    );
    store = ChatStore(ChatDatabase(NativeDatabase.memory()));
    session = CachedTinodeSession(
      remote,
      store,
      userId: alice,
      latestDelay: Duration.zero,
    );
    addTearDown(session.close);
    ends = [];
    session.endedChats.listen(ends.add);
  });

  Future<void> quiet() =>
      Future<void>.delayed(const Duration(milliseconds: 50));

  /// The chat list and every message are on this device.
  Future<void> syncAll() async {
    await session.chatList();
    await session.history(bob, limit: 10);
    await session.history(friends, limit: 10);
  }

  /// The server keeps the user's side of the chat, but no name for it.
  void deleteBob({int lastSeq = 2}) {
    remote.erased.add(bob);
    remote.chats
      ..removeWhere((c) => c.topic == bob)
      ..add(
        chat(
          bob,
          lastSeq: lastSeq,
          read: 1,
          lastMessageAt: at(2),
          nameless: true,
        ),
      );
  }

  void gone(String topic) => remote.emitPresence(
    PresMessage(topic: 'me', event: PresenceEvent.gone, source: topic),
  );

  Future<void> expectKept({int read = 1}) async {
    final kept = (await store.chat(bob))!;
    expect(kept.deleted, isNotNull);
    expect((kept.public?.name, kept.read), ('Bob', read));
    expect(await store.messagesInRanges(bob), hasLength(2));
  }

  Future<void> expectUntouched() async {
    expect((await store.chat(bob))?.deleted, isNull);
    expect(ends, isEmpty);
  }

  group('gone', () {
    setUp(syncAll);

    test("while the user's own side is there: the account was deleted, and "
        'the chat stays', () async {
      deleteBob();
      gone(bob);
      await quiet();

      await expectKept();
      expect(ends.single.topic, bob);
      expect(ends.single.kept?.public?.name, 'Bob');
    });

    test('comes before the server deletes the account', () async {
      gone(bob);
      await quiet();
      await expectKept();
    });

    test("without the user's own side: they deleted the chat on another "
        'device', () async {
      remote.chats.removeWhere((c) => c.topic == bob);
      gone(bob);
      await quiet();

      expect(await store.chat(bob), isNull);
      expect(ends.single.topic, bob);
      expect(ends.single.kept, isNull);
    });

    test('changes nothing when the server gives no answer', () async {
      deleteBob();
      remote.failChatList = const RequestTimeoutException('get', Duration.zero);
      gone(bob);
      await quiet();
      await expectUntouched();
    });
  });

  group('attaching', () {
    setUp(syncAll);

    test('a chat of a deleted account keeps it, read only', () async {
      deleteBob();
      await expectLater(
        session.attach(bob),
        throwsA(isA<FormerChatException>()),
      );
      await expectKept();
      expect(ends.single.kept, isNotNull);

      // Again, it tells nobody a second time.
      await expectLater(
        session.attach(bob),
        throwsA(isA<FormerChatException>()),
      );
      expect(ends, hasLength(1));
    });

    test('a group that was deleted while the user was away', () async {
      remote.erased.add(friends);
      await expectLater(
        session.attach(friends),
        throwsA(isA<FormerChatException>()),
      );
      expect((await store.chat(friends))?.deleted, isNotNull);
      expect(await store.messagesInRanges(friends), hasLength(1));
    });

    test('a user this device has no chat with passes the 404 on', () async {
      remote.erased.add(carol);
      await expectLater(
        session.attach(carol),
        throwsA(isA<ServerException>().having((e) => e.code, 'code', 404)),
      );
      expect(ends, isEmpty);
    });

    test(
      'refused, or without a link, says nothing about the account',
      () async {
        remote.refuseAttach.add(bob);
        await expectLater(session.attach(bob), throwsA(isA<ServerException>()));
        await expectUntouched();

        remote
          ..refuseAttach.clear()
          ..dropConnection();
        await expectLater(session.attach(bob), throwsA(anything));
        await expectUntouched();
      },
    );

    test('works again: the account is back, and so is the chat', () async {
      final before = remote.chats.firstWhere((c) => c.topic == bob);
      deleteBob();
      await expectLater(
        session.attach(bob),
        throwsA(isA<FormerChatException>()),
      );
      remote.erased.clear();
      remote.chats
        ..removeWhere((c) => c.topic == bob)
        ..add(before);

      await session.attach(bob);
      await quiet();
      expect((await store.chat(bob))?.deleted, isNull);
    });
  });

  test('what waited to be sent there goes', () async {
    await syncAll();
    remote.emitStatus(const Suspended());
    await session.send(bob, const PlainText('are you there?'));
    deleteBob();

    remote.emitStatus(const Connected());
    await quiet();

    expect(await session.storedOutgoing(bob), isEmpty);
    await expectKept();
  });

  group('a chat list with a nameless user', () {
    test('who is gone: the chat stays, with nothing unread', () async {
      deleteBob(lastSeq: 4);
      await session.chatList();

      final kept = (await store.chat(bob))!;
      expect(kept.deleted, isNotNull);
      expect((kept.lastSeq, kept.read), (4, 4));
    });

    test('who only has no name: a chat as any', () async {
      remote.chats
        ..removeWhere((c) => c.topic == bob)
        ..add(chat(bob, lastSeq: 4, nameless: true));
      remote.descriptions[bob] = const TopicDescription();
      await session.chatList();
      await expectUntouched();
      expect((await store.chat(bob))?.read, 0);
    });

    for (final failure in <Exception>[
      const ServerException(403, 'denied'),
      const ServerException(500, 'internal error'),
      const RequestTimeoutException('get', Duration.zero),
    ]) {
      test('about whom the server answers $failure: a chat as any', () async {
        deleteBob();
        remote.failProfile = failure;
        await session.chatList();
        await expectUntouched();
      });
    }
  });

  test('a later chat list, which goes on naming it, changes nothing', () async {
    await syncAll();
    deleteBob();
    gone(bob);
    await quiet();

    await session.chatList();
    await session.chat(bob);
    await expectKept();
  });

  test(
    'its calls stay in the history, which asks for no more of them',
    () async {
      remote.histories[bob]!.add(callMessage(bob, 3));
      remote.chats
        ..removeWhere((c) => c.topic == bob)
        ..add(chat(bob, name: 'Bob', lastSeq: 3, lastMessageAt: at(3)));
      await syncAll();
      deleteBob(lastSeq: 3);
      gone(bob);
      await quiet();
      remote.calls.clear();

      session.watchCalls();
      await quiet();
      session.unwatchCalls();

      expect(remote.calls.where((c) => c.contains(bob)), isEmpty);
      final page = await session.storedCallPage(limit: 9);
      expect(page.calls, hasLength(1));
    },
  );
}
