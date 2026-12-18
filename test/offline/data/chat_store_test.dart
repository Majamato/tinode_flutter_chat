import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_database.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store.dart';
import 'package:tinode_flutter_chat/src/offline/domain/chat_merge.dart';
import 'package:tinode_flutter_chat/src/offline/domain/client_id.dart';
import 'package:tinode_flutter_chat/src/offline/domain/seq_ranges.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

import '../../support/fixtures.dart';

void main() {
  late ChatStore store;

  setUp(() {
    store = ChatStore(ChatDatabase(NativeDatabase.memory()));
    addTearDown(store.close);
  });

  group('uncounted seqs', () {
    DataMessage update(
      String topic,
      int seq,
      int target, [
      CallState state = CallState.missed,
    ]) => DataMessage(
      topic: topic,
      seq: seq,
      from: bob,
      time: at(seq),
      head: MessageHead(replaces: ':$target', callState: state),
      content: const PlainText(' '),
    );

    setUp(() async {
      await store.replaceChats([
        chat(bob, lastSeq: 6, read: 3),
        chat(friends, lastSeq: 2),
        chat(carol, lastSeq: 1, read: 1),
      ]);
      await store.putMessages(bob, [
        message(bob, 1),
        update(bob, 2, 1),
        message(bob, 3),
        message(bob, 4),
        update(bob, 5, 4),
        update(bob, 6, 4),
      ]);
      await store.putMessages(friends, [
        message(friends, 1),
        update(friends, 2, 1),
      ]);
      await store.putMessages(carol, [message(carol, 1)]);
    });

    test('only the updates past the read marker, by chat', () async {
      expect(await store.uncountedSeqs(), {
        bob: {5, 6},
        friends: {2},
      });
    });

    test('of one chat', () async {
      expect(await store.uncountedSeqs(topic: friends), {
        friends: {2},
      });
      expect(await store.uncountedSeqs(topic: carol), isEmpty);
    });

    test('an answered call goes with its updates', () async {
      await store.replaceChats([chat(bob, lastSeq: 9, read: 6)]);
      await store.putMessages(bob, [
        message(bob, 7),
        update(bob, 8, 7, CallState.accepted),
        update(bob, 9, 7, CallState.finished),
      ]);

      expect(await store.uncountedSeqs(topic: bob), {
        bob: {7, 8, 9},
      });
    });

    test('a declined call goes with its update', () async {
      await store.replaceChats([chat(bob, lastSeq: 8, read: 6)]);
      await store.putMessages(bob, [
        message(bob, 7),
        update(bob, 8, 7, CallState.declined),
      ]);

      expect(await store.uncountedSeqs(topic: bob), {
        bob: {7, 8},
      });
    });

    test('follows the read marker', () async {
      await store.advanceChat(bob, read: 5);

      expect(await store.uncountedSeqs(topic: bob), {
        bob: {6},
      });
    });
  });

  group('latest messages', () {
    DataMessage update(String topic, int seq, int target) => DataMessage(
      topic: topic,
      seq: seq,
      from: bob,
      time: at(seq),
      head: MessageHead(replaces: ':$target', callState: CallState.missed),
      content: const PlainText(' '),
    );

    test('the newest bubble of each chat, with its updates', () async {
      await store.putMessages(bob, [
        message(bob, 1),
        message(bob, 2),
        update(bob, 3, 2),
        // An update of an older message: counted, not shown.
        update(bob, 4, 1),
      ]);
      await store.putMessages(friends, [message(friends, 7, text: 'hi')]);

      final latest = await store.latestMessages();
      expect(latest.keys, unorderedEquals([bob, friends]));
      expect(latest[bob]!.message?.seq, 2);
      expect(latest[bob]!.updates.map((m) => m.seq), [3]);
      expect(latest[bob]!.newestSeq, 4);
      expect(latest[friends]!.message?.content.text, 'hi');

      final onlyFriends = await store.latestMessages(topic: friends);
      expect(onlyFriends.keys, [friends]);
    });

    test('a chat holding only updates has no message', () async {
      await store.putMessages(bob, [update(bob, 9, 5)]);

      final latest = (await store.latestMessages())[bob]!;
      expect(latest.message, isNull);
      expect(latest.newestSeq, 9);
    });
  });

  group('members', () {
    test('a full list replaces the members, merged', () async {
      await store.replaceMembers(friends, [
        member(bob, name: 'Bob', read: 4, received: 6),
        member(carol, name: 'Carol'),
      ]);
      // A member entry without a profile, older counters, and carol gone.
      await store.replaceMembers(friends, [member(bob, read: 2)]);

      final [bobNow] = await store.members(friends);
      expect(bobNow.userId, bob);
      expect(bobNow.public?.name, 'Bob');
      expect((bobNow.read, bobNow.received), (4, 6));
    });

    test('one member is put, advanced and removed', () async {
      await store.putMember(friends, member(bob, name: 'Bob'));
      await store.advanceMember(friends, bob, read: 5);
      await store.advanceMember(friends, bob, received: 7);
      await store.advanceMember(friends, carol, read: 9);

      final bobNow = (await store.member(friends, bob))!;
      expect((bobNow.read, bobNow.received), (5, 7));
      expect(await store.member(friends, carol), isNull);

      await store.removeMember(friends, bob);
      expect(await store.members(friends), isEmpty);
    });

    test('members go with their chat', () async {
      await store.replaceChats([chat(friends), chat(bob)]);
      await store.putMember(friends, member(carol));
      await store.putMember(bob, member(bob));

      await store.mergeChats([Subscription(topic: bob, deleted: at(1))]);
      expect(await store.members(bob), isEmpty);

      await store.replaceChats([]);
      expect(await store.members(friends), isEmpty);
    });
  });

  group('chats', () {
    test('a full sync replaces the list', () async {
      await store.replaceChats([chat(bob, name: 'Bob'), chat(friends)]);
      await store.replaceChats([chat(bob, name: 'Bob')]);
      expect((await store.chats()).map((c) => c.topic), [bob]);
      expect((await store.chat(bob))?.public?.name, 'Bob');
    });

    test('a partial sync merges and drops removed chats', () async {
      await store.replaceChats([
        chat(bob, name: 'Bob', lastSeq: 3),
        chat('usrDave'),
      ]);
      await store.mergeChats([
        const Subscription(topic: bob, lastSeq: 5),
        Subscription(topic: 'usrDave', deleted: at(1)),
        chat(carol, name: 'Carol'),
      ]);

      final chats = {for (final c in await store.chats()) c.topic: c};
      expect(chats.keys, unorderedEquals([bob, carol]));
      expect(chats[bob]!.lastSeq, 5);
      expect(chats[bob]!.public?.name, 'Bob');
    });

    test('a removed group stays, lost, until its access comes again', () async {
      await store.replaceChats([chat(friends, name: 'Friends', lastSeq: 2)]);
      await store.putMessages(friends, [message(friends, 2)]);
      await store.mergeChats([
        Subscription(topic: friends, deleted: at(5)),
        // Never here, or deleted here.
        Subscription(topic: 'grpHikers', deleted: at(6)),
      ]);
      await store.advanceChat(friends, read: 2);

      final lost = (await store.chats()).single;
      expect((lost.deleted, lost.read), (at(5), 2));
      expect(lost.public?.name, 'Friends');
      expect(await store.messagesInRanges(friends), hasLength(1));

      await store.mergeChats([chat(friends, lastSeq: 3)]);
      expect((await store.chat(friends))?.deleted, isNull);
    });

    test('a group lost live takes no time of its own', () async {
      await store.replaceChats([
        chat(friends, lastSeq: 2, lastMessageAt: at(3)),
        chat('grpHikers'),
      ]);
      await store.loseChat(friends);
      await store.loseChat('grpHikers');

      expect((await store.chat(friends))?.deleted, at(3));
      expect((await store.chat('grpHikers'))?.deleted, isNotNull);
      expect(
        chatListWatermark(await store.chats()),
        at(3).subtract(const Duration(milliseconds: 1)),
      );
    });

    test('advanceChat raises counters of known chats only', () async {
      await store.replaceChats([chat(bob, lastSeq: 3, read: 1)]);
      await store.advanceChat(bob, lastSeq: 4, read: 4, lastMessageAt: at(4));
      await store.advanceChat(carol, lastSeq: 9);

      final stored = (await store.chat(bob))!;
      expect(stored.lastSeq, 4);
      expect(stored.read, 4);
      expect(stored.lastMessageAt, at(4));
      expect(await store.chat(carol), isNull);
    });

    test('forgetLastSeen drops every stored last seen', () async {
      await store.replaceChats([
        chat(bob, name: 'Bob', seen: at(2)),
        chat(carol, name: 'Carol'),
      ]);
      await store.forgetLastSeen();

      final chats = await store.chats();
      expect(chats.map((c) => c.seen), [null, null]);
      expect(
        chats.map((c) => c.public?.name),
        unorderedEquals(['Bob', 'Carol']),
      );
    });
  });

  group('messages', () {
    test('a page is stored with what it covered', () async {
      await store.putMessages(bob, [
        message(bob, 2),
        message(bob, 3),
      ], covering: const SeqRange(1, 4));

      expect(await store.coverage(bob), SeqRanges(const [SeqRange(1, 4)]));
      expect(
        (await store.messagesIn(
          bob,
          from: 1,
          before: 10,
          limit: 1,
        )).map((m) => m.seq),
        [3],
      );
      expect(await store.messagesIn(bob, from: 1, before: 10, limit: 5), [
        message(bob, 2),
        message(bob, 3),
      ]);
    });

    test('a live message extends only a coverage it follows', () async {
      await store.putMessages(bob, [
        message(bob, 1),
      ], covering: const SeqRange(1, 2));
      await store.putLive(message(bob, 2));
      await store.putLive(message(bob, 5));

      expect(await store.coverage(bob), SeqRanges(const [SeqRange(1, 3)]));
      expect(
        (await store.messagesIn(
          bob,
          from: 1,
          before: 9,
          limit: 9,
        )).map((m) => m.seq),
        [1, 2, 5],
      );
    });

    test('deleted messages go but stay covered; uncover forgets', () async {
      await store.putMessages(bob, [
        message(bob, 1),
        message(bob, 2),
      ], covering: const SeqRange(1, 3));

      await store.deleteMessages(bob, const [SeqRange.single(1)]);
      expect(
        (await store.messagesIn(
          bob,
          from: 1,
          before: 9,
          limit: 9,
        )).map((m) => m.seq),
        [2],
      );
      expect((await store.coverage(bob)).covers(1), isTrue);

      await store.uncover(bob, const [SeqRange.single(1)]);
      expect((await store.coverage(bob)).covers(1), isFalse);
    });

    test('messages are found by client ID', () async {
      final sent = DataMessage(
        topic: bob,
        seq: 7,
        time: at(7),
        from: alice,
        head: MessageHead.fromJson(const {clientIdHeadKey: 'cid'}),
        content: const PlainText('mine'),
      );
      await store.putLive(sent);
      expect(await store.messageWithClientId(bob, 'cid'), sent);
    });

    test('the synced delete ID never moves back', () async {
      await store.setSyncedDeleteId(bob, 3);
      await store.setSyncedDeleteId(bob, 2);
      expect(await store.syncedDeleteId(bob), 3);
    });
  });

  group('outbox', () {
    test('keeps entries in order with their payloads', () async {
      final publish = await store.enqueuePublish(
        bob,
        'cid',
        const DraftyContent(Drafty(text: 'bold')),
        at(1),
      );
      await store.enqueueDelete(
        bob,
        const [SeqRange(1, 3)],
        hard: true,
        createdAt: at(2),
      );

      final entries = await store.outbox();
      expect(entries.map((e) => e.kind), [
        OutboxKind.publish,
        OutboxKind.delete,
      ]);
      expect(entries.first.content, const DraftyContent(Drafty(text: 'bold')));
      expect(entries.last.ranges, const [SeqRange(1, 3)]);
      expect(entries.last.hard, isTrue);
      expect((await store.outboxByClientId('cid'))?.id, publish.id);
    });

    test('read markers keep only the newest', () async {
      await store.enqueueRead(bob, 3, at(1));
      await store.enqueueRead(bob, 5, at(2));
      await store.enqueueRead(bob, 4, at(3));

      final reads = await store.outbox(topic: bob);
      expect(reads.map((e) => e.seq), [5]);
    });

    test('a failure is kept and cleared', () async {
      final entry = await store.enqueuePublish(
        bob,
        'cid',
        const PlainText('x'),
        at(1),
      );
      await store.updateOutbox(entry.id, failure: ChatFailure.rejected);
      expect(
        (await store.outboxEntry(entry.id))?.failure,
        ChatFailure.rejected,
      );

      await store.updateOutbox(entry.id, clearFailure: true);
      expect((await store.outboxEntry(entry.id))?.failed, isFalse);
    });

    test('a publish completes once', () async {
      final entry = await store.enqueuePublish(
        bob,
        'cid',
        const PlainText('x'),
        at(1),
      );
      final sent = message(bob, 1, from: alice, text: 'x');

      expect(await store.completePublish(entry, sent), isTrue);
      expect(await store.completePublish(entry, sent), isFalse);
      expect(await store.outbox(), isEmpty);
      expect((await store.coverage(bob)).covers(1), isTrue);
    });
  });

  test('deleteChat forgets the chat and hands back its outbox', () async {
    await store.replaceChats([chat(bob), chat(friends)]);
    await store.putMember(bob, member(bob, name: 'Bob'));
    await store.putMessages(bob, [
      message(bob, 1),
    ], covering: const SeqRange(1, 2));
    await store.setSyncedDeleteId(bob, 3);
    await store.enqueuePublish(bob, 'cid', const PlainText('hi'), at(1));
    await store.enqueuePublish(friends, 'other', const PlainText('hi'), at(1));

    final dropped = await store.deleteChat(bob);

    expect(dropped.map((e) => e.clientId), ['cid']);
    expect((await store.chats()).map((c) => c.topic), [friends]);
    expect(await store.members(bob), isEmpty);
    expect(await store.messagesIn(bob, from: 1, before: 10, limit: 5), isEmpty);
    expect(await store.coverage(bob), SeqRanges.empty);
    expect(await store.syncedDeleteId(bob), 0);
    expect((await store.outbox()).map((e) => e.clientId), ['other']);
  });

  test('a chat removed by a sync takes its messages along', () async {
    await store.replaceChats([chat(bob)]);
    await store.putMessages(bob, [
      message(bob, 1),
    ], covering: const SeqRange(1, 2));

    await store.mergeChats([Subscription(topic: bob, deleted: at(1))]);

    expect(await store.messagesIn(bob, from: 1, before: 10, limit: 5), isEmpty);
  });
}
