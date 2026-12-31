import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/offline/data/cached_tinode_session.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_database.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store.dart';
import 'package:tinode_flutter_chat/src/offline/domain/client_id.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outbox_event.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outgoing_message.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

void main() {
  late FakeTinodeSession remote;
  late ChatStore store;
  late CachedTinodeSession session;
  late List<OutboxEvent> events;

  setUp(() async {
    remote = FakeTinodeSession(
      chats: [chat(bob, name: 'Bob', lastSeq: 3, lastMessageAt: at(3))],
      histories: {
        bob: [
          message(bob, 1),
          message(bob, 2, from: alice, text: 'frist'),
          message(bob, 3),
        ],
      },
    );
    store = ChatStore(ChatDatabase(NativeDatabase.memory()));
    session = CachedTinodeSession(remote, store, userId: alice);
    addTearDown(session.close);
    events = [];
    session.outbox.listen(events.add);
    await session.attach(bob);
    await session.history(bob, limit: 32);
  });

  void goOffline() => remote.emitStatus(
    const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
  );

  Future<void> goOnline() async {
    remote.emitStatus(const Connected());
    await settle();
    await settle();
  }

  List<String> sent(String request) =>
      remote.calls.where((c) => c.startsWith('$request $bob')).toList();

  Future<List<int>> stored() async => [
    for (final m in await store.messagesInRanges(bob)) m.seq,
  ];

  test('is sent as a replacement of the message, and kept', () async {
    final edit = await session.edit(bob, 2, const PlainText('first'));
    expect(edit.replaces, 2);
    await settle();

    expect(sent('publish'), ['publish $bob first']);
    expect(remote.publishHeads.single, {
      'replace': ':2',
      clientIdHeadKey: edit.clientId,
    });
    final kept = (await store.messagesInRanges(bob)).last;
    expect((kept.seq, kept.head?.replacesSeq), (4, 2));
    expect(await session.storedOutgoing(bob), isEmpty);
  });

  test('made offline, waits, and only the newest goes', () async {
    goOffline();
    final first = await session.edit(bob, 2, const PlainText('firs'));
    await session.edit(bob, 2, const PlainText('first'));
    await session.edit(bob, 7, const PlainText('another message'));

    expect(events, contains(OutgoingDiscarded(bob, first.clientId)));
    expect(
      [for (final m in await session.storedOutgoing(bob)) m.content.text],
      ['first', 'another message'],
    );

    await goOnline();
    expect(sent('publish'), [
      'publish $bob first',
      'publish $bob another message',
    ]);
  });

  test('a lost reply does not send it twice', () async {
    remote
      ..echo = false
      ..loseNextAck = const ConnectionClosedException('dropped');
    await session.edit(bob, 2, const PlainText('first'));
    await settle();
    await goOnline();

    expect(sent('publish'), hasLength(1));
    expect(await session.storedOutgoing(bob), isEmpty);
    expect((await store.messagesInRanges(bob)).last.head?.replacesSeq, 2);
  });

  test('a refused one can be sent again, still as an edit', () async {
    remote.failPublish = const ServerException(403, 'denied');
    final edit = await session.edit(bob, 2, const PlainText('first'));
    await settle();
    final failed = (await session.storedOutgoing(bob)).single;
    expect((failed.status, failed.replaces), (OutgoingStatus.failed, 2));

    await session.retry(edit.clientId);
    await settle();
    expect(remote.publishHeads.last?['replace'], ':2');
    expect(await session.storedOutgoing(bob), isEmpty);
  });

  group('deleting the message', () {
    test('deletes its edits everywhere too', () async {
      await session.edit(bob, 2, const PlainText('second'));
      await settle();
      await session.edit(bob, 2, const PlainText('first'));
      await settle();

      await session.delete(bob, [const SeqRange.single(2)], forEveryone: true);
      await settle();

      expect(sent('delete'), ['delete $bob 2-3,4-5,5-6 hard']);
      expect(await stored(), [1, 3]);
    });

    test("leaves someone else's claimed edit alone", () async {
      await store.putLive(
        DataMessage(
          topic: bob,
          seq: 4,
          from: bob,
          time: at(4),
          head: const MessageHead(replaces: ':2'),
          content: const PlainText('forged'),
        ),
      );

      await session.delete(bob, [const SeqRange.single(2)], forEveryone: false);
      await settle();

      expect(sent('delete'), ['delete $bob 2-3']);
    });

    test('drops an edit still waiting', () async {
      goOffline();
      final edit = await session.edit(bob, 2, const PlainText('first'));
      await session.delete(bob, [const SeqRange.single(2)], forEveryone: true);
      expect(events.last, OutgoingDiscarded(bob, edit.clientId));

      await goOnline();
      expect(sent('publish'), isEmpty);
      expect(sent('delete'), ['delete $bob 2-3 hard']);
    });

    test('takes along an edit on its way', () async {
      final hold = remote.holdAck = Completer<void>();
      await session.edit(bob, 2, const PlainText('first'));
      await settle();
      await session.delete(bob, [const SeqRange.single(2)], forEveryone: true);
      await settle();
      remote.holdAck = null;
      hold.complete();
      await settle();
      await settle();

      // Whether the echo or the reply told its seq first.
      final deleted = sent('delete').single;
      expect(deleted, startsWith('delete $bob 2-3'));
      expect(deleted, contains('4-5'));
      expect(remote.histories[bob]!.map((m) => m.seq), [1, 3]);
      expect(await stored(), [1, 3]);
    });

    test('by another device drops an edit still waiting', () async {
      // The edit waits behind a message on its way.
      final hold = remote.holdAck = Completer<void>();
      await session.send(bob, const PlainText('hello'));
      await session.edit(bob, 2, const PlainText('first'));
      await settle();
      remote.recordDeletion(bob, [const SeqRange.single(2)]);
      await session.catchUp(bob, limit: 32);
      remote.holdAck = null;
      hold.complete();
      await settle();

      expect(sent('publish'), ['publish $bob hello']);
      expect(await session.storedOutgoing(bob), isEmpty);
    });
  });
}
