import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/send_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_state.dart';
import 'package:tinode_flutter_chat/src/chats/domain/load_status.dart';
import 'package:tinode_flutter_chat/src/offline/domain/client_id.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outgoing_message.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/session/application/background_policy.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_chat_features.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

void main() {
  late FakeTinodeSession session;
  late ProviderContainer container;

  setUp(() async {
    session = FakeTinodeSession(
      chats: [
        chat(bob, name: 'Bob', lastSeq: 3, read: 1, lastMessageAt: at(3)),
      ],
      histories: {
        bob: [message(bob, 1), message(bob, 2, from: alice), message(bob, 3)],
      },
    );
    container = await loggedInContainer(session)
      ..listen(chatListControllerProvider, (_, _) {});
    await settle();
  });

  ProviderSubscription<ChatState> openChat([String topic = bob]) =>
      container.listen(chatControllerProvider(topic), (_, _) {});

  ChatState chatState([String topic = bob]) =>
      container.read(chatControllerProvider(topic));

  group('last seen', () {
    setUp(() {
      session.descriptions[bob] = TopicDescription(seen: LastSeen(when: at(9)));
    });

    test('a direct chat takes it from its description', () async {
      openChat();
      await settle();

      expect(session.calls, contains('description $bob'));
      expect(container.read(chatSummaryProvider(bob))?.lastSeen, at(9));
    });

    test('nothing is asked while the host turns presence off', () async {
      final offline = FakeTinodeSession(
        chats: [chat(bob, name: 'Bob', lastSeq: 1, lastMessageAt: at(1))],
        histories: {
          bob: [message(bob, 1)],
        },
      );
      offline.descriptions[bob] = TopicDescription(seen: LastSeen(when: at(9)));
      final off = await loggedInContainer(
        offline,
        features: const TinodeChatFeatures(presence: false),
      );
      off.listen(chatListControllerProvider, (_, _) {});
      await settle();
      off.listen(chatControllerProvider(bob), (_, _) {});
      await settle();

      expect(offline.calls, contains('attach $bob'));
      expect(offline.calls, isNot(contains('description $bob')));
      expect(off.read(chatSummaryProvider(bob))?.lastSeen, isNull);
    });

    test('nor for a group', () async {
      session.histories[friends] = [message(friends, 1)];
      openChat(friends);
      await settle();

      expect(session.calls, isNot(contains('description $friends')));
    });
  });

  test('attaches, loads history and marks it read', () async {
    openChat();
    expect(chatState().status, LoadStatus.loading);
    await settle();

    expect(chatState().status, LoadStatus.ready);
    expect(chatState().seqs, [1, 2, 3]);
    expect(chatState().bySeq[2]!.isOwn, isTrue);
    expect(chatState().hasOlder, isFalse);
    expect(
      session.calls,
      containsAllInOrder(['attach $bob', 'history $bob', 'markRead $bob 3']),
    );
    expect(container.read(chatSummaryProvider(bob))?.unread, 0);
  });

  group('after a reconnect', () {
    setUp(() async {
      openChat();
      await settle();
      session.calls.clear();
    });

    test('fetches what it missed by seq and marks it read', () async {
      session.histories[bob]!.addAll([message(bob, 4), message(bob, 5)]);

      session.emitStatus(const Connected());
      await settle();

      expect(session.calls.where((c) => c.contains(bob)), [
        'members $bob',
        'history $bob since 4',
        'deleteLog $bob since 1',
        'markRead $bob 5',
      ]);
      expect(chatState().seqs, [1, 2, 3, 4, 5]);
    });

    test('a full page of missed messages starts over from it', () async {
      session.histories[bob]!.addAll([
        for (var seq = 4; seq < 4 + historyPageSize; seq++) message(bob, seq),
      ]);

      session.emitStatus(const Connected());
      await settle();

      expect(session.calls, isNot(contains('detach $bob')));
      expect(chatState().seqs.first, 4);
      expect(chatState().seqs.last, 3 + historyPageSize);
      expect(chatState().hasOlder, isTrue);

      // The older page comes from the cache: no request for it.
      session.calls.clear();
      await container.read(chatControllerProvider(bob).notifier).loadOlder();
      expect(chatState().seqs.first, 1);
      expect(chatState().hasOlder, isFalse);
      expect(session.calls.where((c) => c.startsWith('history')), isEmpty);
    });

    test('deletions made meanwhile are applied', () async {
      session
        ..recordDeletion(bob, const [SeqRange.single(2)])
        ..emitStatus(const Connected());
      await settle();

      expect(chatState().seqs, [1, 3]);
    });
  });

  test('a message arriving during the load is kept', () async {
    final hold = session.holdHistory = Completer<void>();
    openChat();
    await settle();

    session.emitMessage(message(bob, 4));
    hold.complete();
    await settle();

    expect(chatState().seqs, [1, 2, 3, 4]);
  });

  test('live messages merge and are marked read', () async {
    openChat();
    await settle();

    session.emitMessage(message(bob, 4, text: 'live'));

    expect(chatState().bySeq[4]!.content.text, 'live');
    expect(session.calls.last, 'markRead $bob 4');
  });

  test('a burst of live messages sends one read marker a second', () async {
    openChat();
    await settle();

    session
      ..emitMessage(message(bob, 4))
      ..emitMessage(message(bob, 5))
      ..emitMessage(message(bob, 6));

    expect(container.read(chatSummaryProvider(bob))?.unread, 0);
    expect(session.calls.where((c) => c.startsWith('markRead')), [
      'markRead $bob 3',
      'markRead $bob 4',
    ]);
    await Future<void>.delayed(readMarkerInterval);
    expect(session.calls.where((c) => c.startsWith('markRead')), [
      'markRead $bob 3',
      'markRead $bob 4',
      'markRead $bob 6',
    ]);
  });

  test('a read marker held back goes out when the chat closes', () async {
    final open = openChat();
    await settle();
    session
      ..emitMessage(message(bob, 4))
      ..emitMessage(message(bob, 5));

    open.close();
    await settle();

    expect(
      session.calls,
      containsAllInOrder(['markRead $bob 4', 'markRead $bob 5', 'detach $bob']),
    );
  });

  group('while the app is hidden', () {
    BackgroundPolicy policy() =>
        container.read(backgroundPolicyProvider.notifier);

    test('a message that arrives is read only once it is shown', () async {
      openChat();
      await settle();
      policy().hidden();
      session
        ..calls.clear()
        ..emitMessage(message(bob, 4))
        ..emitMessage(message(bob, 5));
      await settle();

      expect(chatState().seqs.last, 5);
      expect(container.read(chatSummaryProvider(bob))?.unread, 2);
      expect(session.calls, isNot(contains(startsWith('markRead'))));

      policy().shown();
      await settle();
      expect(container.read(chatSummaryProvider(bob))?.unread, 0);
      expect(session.calls.where((c) => c.startsWith('markRead')), [
        'markRead $bob 5',
      ]);
    });

    test('nor is one fetched after a reconnect, or the chat closed '
        'meanwhile', () async {
      final open = openChat();
      await settle();
      policy().hidden();
      session
        ..calls.clear()
        ..histories[bob]!.add(message(bob, 4))
        ..emitStatus(const Connected());
      await settle();
      expect(chatState().seqs.last, 4);

      open.close();
      await settle();
      policy().shown();
      await settle();
      expect(session.calls, isNot(contains(startsWith('markRead'))));
    });
  });

  test('messages of other chats are ignored', () async {
    openChat();
    await settle();

    session.emitMessage(message(friends, 9));

    expect(chatState().seqs, [1, 2, 3]);
  });

  // The latest catch-up has cached Bob's chat: these open Carol's, which
  // this device hasn't seen yet.
  test('a history failure can be retried', () async {
    session
      ..chats.add(chat(carol, name: 'Carol', lastSeq: 1, lastMessageAt: at(9)))
      ..histories[carol] = [message(carol, 1)]
      ..failHistory = const ServerException(403, 'denied');
    openChat(carol);
    await settle();

    expect(chatState(carol).status, LoadStatus.failed);
    expect(chatState(carol).failure, ChatFailure.rejected);

    container.read(chatControllerProvider(carol).notifier).reload();
    await settle();
    expect(chatState(carol).status, LoadStatus.ready);
  });

  test('loads older pages before the first message', () async {
    const last = historyPageSize + 5;
    session
      ..chats.add(
        chat(carol, name: 'Carol', lastSeq: last, lastMessageAt: at(last)),
      )
      ..histories[carol] = [
        for (var seq = 1; seq <= last; seq++) message(carol, seq),
      ];
    openChat(carol);
    await settle();
    expect(chatState(carol).hasOlder, isTrue);
    expect(chatState(carol).firstSeq, 6);

    await container.read(chatControllerProvider(carol).notifier).loadOlder();

    expect(chatState(carol).firstSeq, 1);
    expect(chatState(carol).hasOlder, isFalse);
    expect(chatState(carol).loadingOlder, isFalse);
    expect(session.calls, contains('history $carol before 6'));
  });

  group('older pages of a chat with a gap', () {
    /// Bob's messages 4 to 10 were missed, but for 10: it was fetched alone,
    /// as the check of a call does.
    setUp(() async {
      openChat().close();
      await settle();
      session.histories[bob]!.addAll([
        for (var seq = 4; seq <= 10; seq++) message(bob, seq),
      ]);
      await container
          .read(activeSessionProvider)!
          .history(bob, since: 10, limit: 16);
      session.calls.clear();
    });

    Iterable<String> olderRequests() =>
        session.calls.where((c) => c.contains(' before '));

    test('asked for offline, they load once the link is back', () async {
      session.emitStatus(
        const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
      );
      openChat();
      await settle();
      expect(chatState().seqs, [10]);

      await container.read(chatControllerProvider(bob).notifier).loadOlder();
      expect(chatState().seqs, [10]);
      expect(chatState().hasOlder, isTrue);
      expect(chatState().loadingOlder, isFalse);

      session.emitStatus(const Connected());
      await settle();
      await settle();

      expect(chatState().seqs, [for (var seq = 1; seq <= 10; seq++) seq]);
      expect(chatState().hasOlder, isFalse);

      // Only once: the next reconnect has nothing to make up for.
      session.emitStatus(const Connected());
      await settle();
      await settle();
      expect(olderRequests(), hasLength(1));
    });

    test('nobody asked for stay unloaded after a reconnect', () async {
      openChat();
      await settle();
      session.emitStatus(const Connected());
      await settle();

      expect(chatState().seqs, [10]);
      expect(olderRequests(), isEmpty);
    });

    test('one that lands after the chat started over leaves no hole', () async {
      openChat();
      await settle();
      final notifier = container.read(chatControllerProvider(bob).notifier);

      final hold = session.holdHistory = Completer<void>();
      final loading = notifier.loadOlder();
      await settle();
      expect(olderRequests(), hasLength(1));
      // Only the older page waits.
      session.holdHistory = null;

      const last = 20 + historyPageSize;
      session.histories[bob]!.addAll([
        for (var seq = 11; seq <= last; seq++) message(bob, seq),
      ]);
      session.emitStatus(const Connected());
      await settle();
      expect(chatState().firstSeq, 21);

      hold.complete();
      await loading;
      expect(chatState().firstSeq, 21);
      expect(chatState().hasOlder, isTrue);
      expect(chatState().loadingOlder, isFalse);

      await notifier.loadOlder();
      expect(chatState().seqs, [for (var seq = 1; seq <= last; seq++) seq]);
      expect(chatState().hasOlder, isFalse);
    });
  });

  test('opening a chat the list lacks fetches that chat', () async {
    // The server makes the 1:1 chat on attach; its creator gets no pres.
    session.chats.add(chat(carol, name: 'Carol', lastMessageAt: at(9)));
    session.calls.clear();
    openChat(carol);
    await settle();

    expect(session.calls, containsAllInOrder(['attach $carol', 'chat $carol']));
    expect(session.calls, isNot(contains('chatList')));
    expect(container.read(chatSummaryProvider(carol))?.title, 'Carol');
  });

  test('opening a listed chat fetches neither it nor the list', () async {
    session.calls.clear();
    openChat();
    await settle();
    expect(session.calls, isNot(contains('chatList')));
    expect(session.calls, isNot(contains('chat $bob')));
  });

  test('detaches when the chat closes', () async {
    final chat = openChat();
    await settle();

    chat.close();
    await container.pump();
    await settle();

    expect(session.calls, contains('detach $bob'));
  });

  group('send', () {
    test('publishes, shows the message and dedups the echo', () async {
      openChat();
      container.listen(sendControllerProvider(bob), (_, _) {});
      await settle();

      final sent = await container
          .read(sendControllerProvider(bob).notifier)
          .send('  hello  ');
      await settle();

      expect(sent, isTrue);
      expect(session.calls, contains('publish $bob hello'));
      expect(chatState().seqs, [1, 2, 3, 4]);
      expect(chatState().bySeq[4]!.isOwn, isTrue);
      expect(chatState().bySeq[4]!.content.text, 'hello');
      expect(container.read(sendControllerProvider(bob)).hasError, isFalse);
    });

    test('blank text is not sent', () async {
      openChat();
      await settle();

      final sent = await container
          .read(sendControllerProvider(bob).notifier)
          .send('   ');

      expect(sent, isFalse);
      expect(session.calls, isNot(contains(startsWith('publish'))));
    });

    test('a refused message is marked failed and can be retried', () async {
      openChat();
      container.listen(sendControllerProvider(bob), (_, _) {});
      await settle();
      session.failPublish = const ServerException(403, 'denied');

      final sent = await container
          .read(sendControllerProvider(bob).notifier)
          .send('hello');
      await settle();

      expect(sent, isTrue);
      expect(chatState().seqs, [1, 2, 3]);
      final id = chatState().outgoingIds.single;
      expect(chatState().outgoingById[id]!.status, OutgoingStatus.failed);
      expect(chatState().outgoingById[id]!.failure, ChatFailure.rejected);

      await container.read(chatControllerProvider(bob).notifier).retry(id);
      await settle();

      expect(chatState().outgoingIds, isEmpty);
      expect(chatState().bySeq[4]!.content.text, 'hello');
      expect(chatState().bySeq[4]!.clientId, id);
    });

    test('a failed message can be discarded', () async {
      openChat();
      await settle();
      session.failPublish = const ServerException(403, 'denied');
      await container.read(sendControllerProvider(bob).notifier).send('hi');
      await settle();

      final id = chatState().outgoingIds.single;
      await container.read(chatControllerProvider(bob).notifier).discard(id);

      expect(chatState().outgoingIds, isEmpty);
      expect(session.calls.where((c) => c.startsWith('publish')), hasLength(1));
    });

    test('offline it waits in the outbox and goes out on connect', () async {
      openChat();
      await settle();
      session.emitStatus(
        const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
      );

      final sent = await container
          .read(sendControllerProvider(bob).notifier)
          .send('later');
      await settle();

      expect(sent, isTrue);
      final id = chatState().outgoingIds.single;
      expect(chatState().outgoingById[id]!.status, OutgoingStatus.queued);
      expect(session.calls, isNot(contains('publish $bob later')));

      session.emitStatus(const Connected());
      await settle();
      await settle();

      expect(
        session.calls.where((c) => c == 'publish $bob later'),
        hasLength(1),
      );
      expect(session.publishHeads.last, {clientIdHeadKey: id});
      expect(chatState().outgoingIds, isEmpty);
      expect(chatState().bySeq[4]!.content.text, 'later');
    });

    test('a lost ack is found on the server, not sent twice', () async {
      openChat();
      await settle();
      // No echo either: only a look at the server can tell it arrived.
      session
        ..echo = false
        ..loseNextAck = const ConnectionClosedException('dropped');

      await container.read(sendControllerProvider(bob).notifier).send('once');
      await settle();
      expect(chatState().outgoingIds, hasLength(1));

      session.emitStatus(const Connected());
      await settle();
      await settle();

      expect(
        session.calls.where((c) => c == 'publish $bob once'),
        hasLength(1),
      );
      expect(session.calls, contains('history $bob since 4'));
      expect(chatState().outgoingIds, isEmpty);
      expect(chatState().bySeq[4]!.content.text, 'once');
    });
  });

  group('delete', () {
    test('hides the messages at once and tells the server', () async {
      openChat();
      await settle();

      await container.read(chatControllerProvider(bob).notifier).delete({
        1,
        2,
      }, forEveryone: false);
      expect(chatState().seqs, [3]);
      await settle();

      expect(session.calls, contains('delete $bob 1-3'));
    });

    test('for everyone asks for a hard delete', () async {
      openChat();
      await settle();

      await container.read(chatControllerProvider(bob).notifier).delete({
        3,
      }, forEveryone: true);
      await settle();

      expect(session.calls, contains('delete $bob 3-4 hard'));
    });

    test('a refused delete brings the messages back', () async {
      openChat();
      await settle();
      session.failDelete = const ServerException(403, 'denied');

      await container.read(chatControllerProvider(bob).notifier).delete({
        3,
      }, forEveryone: true);
      expect(chatState().seqs, [1, 2]);
      await settle();
      await settle();

      expect(chatState().seqs, [1, 2, 3]);
    });

    test('pres del from another session is applied', () async {
      openChat();
      await settle();

      session.emitPresence(
        const PresMessage(
          topic: bob,
          event: PresenceEvent.deleted,
          lastDeleteId: 1,
          deletedRanges: [SeqRange.single(1)],
        ),
      );
      await settle();

      expect(chatState().seqs, [2, 3]);
    });
  });

  group('from the cache', () {
    test('a reopened chat shows before the server answers', () async {
      final first = openChat();
      await settle();
      first.close();
      await settle();

      final hold = session.holdHistory = Completer<void>();
      session.histories[bob]!.add(message(bob, 4));
      openChat();
      await settle();

      expect(chatState().status, LoadStatus.ready);
      expect(chatState().seqs, [1, 2, 3]);

      hold.complete();
      await settle();
      expect(chatState().seqs, [1, 2, 3, 4]);
    });

    test('offline, a cached chat stays ready', () async {
      final first = openChat();
      await settle();
      first.close();
      await settle();

      session.emitStatus(
        const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
      );
      openChat();
      await settle();

      expect(chatState().status, LoadStatus.ready);
      expect(chatState().seqs, [1, 2, 3]);
    });
  });

  group('read marker', () {
    /// The list hears of message [seq]. The history doesn't have it unless
    /// the test adds it: otherwise it was deleted before it was read.
    void listed(int seq) => session.emitPresence(
      PresMessage(
        topic: 'me',
        event: PresenceEvent.message,
        source: bob,
        seq: seq,
      ),
    );

    int? unread() => container.read(chatSummaryProvider(bob))?.unread;
    int? readUpTo() => container.read(chatSummaryProvider(bob))?.read;

    /// Opens the chat once, so the cache holds it, and closes it.
    Future<void> cacheChat() async {
      final first = openChat();
      await settle();
      first.close();
      await settle();
    }

    test('reaches the server when the chat opens from the cache', () async {
      await cacheChat();

      openChat();
      await settle();

      expect(chatState().seqs, [1, 2, 3]);
      expect(session.serverRead[bob], 3);
    });

    test('covers newest messages that were deleted', () async {
      listed(5);

      openChat();
      await settle();

      expect(chatState().seqs, [1, 2, 3]);
      expect(session.serverRead[bob], 5);
      expect(unread(), 0);
    });

    test('covers a chat with every message deleted', () async {
      session = FakeTinodeSession(
        chats: [chat(bob, name: 'Bob', lastSeq: 2, lastMessageAt: at(2))],
        histories: {bob: []},
      );
      container = await loggedInContainer(session)
        ..listen(chatListControllerProvider, (_, _) {});
      await settle();

      openChat();
      await settle();

      expect(chatState().seqs, isEmpty);
      expect(session.serverRead[bob], 2);
      expect(unread(), 0);
    });

    test('offline, stays at what the cache shows', () async {
      await cacheChat();
      listed(5);
      session.emitStatus(
        const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
      );

      openChat();
      await settle();

      expect(chatState().seqs, [1, 2, 3]);
      expect(session.calls, isNot(contains('markRead $bob 5')));
      expect(readUpTo(), 3);
    });

    test('stays at what the cache shows when the fetch fails', () async {
      await cacheChat();
      listed(5);
      session.failHistory = const ServerException(500, 'failed');

      openChat();
      await settle();

      expect(chatState().seqs, [1, 2, 3]);
      expect(session.calls, isNot(contains('markRead $bob 5')));
      expect(readUpTo(), 3);
    });

    test('stays at what the cache shows until the server answers', () async {
      await cacheChat();
      listed(5);
      final hold = session.holdHistory = Completer<void>();

      openChat();
      await settle();

      expect(session.calls, isNot(contains('markRead $bob 5')));
      expect(readUpTo(), 3);
      hold.complete();
      await settle();
    });

    test('follows newer messages that exist', () async {
      await cacheChat();
      session.histories[bob]!.addAll([message(bob, 4), message(bob, 5)]);
      listed(5);

      openChat();
      await settle();

      expect(chatState().seqs, [1, 2, 3, 4, 5]);
      expect(session.serverRead[bob], 5);
      expect(unread(), 0);
    });

    test('goes by the loaded messages for a chat not listed yet', () async {
      session.histories[carol] = [message(carol, 1), message(carol, 2)];

      openChat(carol);
      await settle();

      expect(chatState(carol).status, LoadStatus.ready);
      expect(session.serverRead[carol], 2);
    });
  });
}
