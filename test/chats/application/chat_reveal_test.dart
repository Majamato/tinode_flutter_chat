import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_state.dart';
import 'package:tinode_flutter_chat/src/chats/domain/message_reveal.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/session/application/background_policy.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

void main() {
  late FakeTinodeSession session;
  late ProviderContainer container;

  setUp(() async {
    session = FakeTinodeSession(
      chats: [chat(bob, name: 'Bob', lastSeq: 100, lastMessageAt: at(100))],
      histories: {
        bob: [for (var seq = 1; seq <= 100; seq++) message(bob, seq)],
      },
    );
    container = await loggedInContainer(session)
      ..listen(chatListControllerProvider, (_, _) {});
    await settle();
  });

  ChatController openChat() {
    container.listen(chatControllerProvider(bob), (_, _) {});
    return container.read(chatControllerProvider(bob).notifier);
  }

  ChatState chatState() => container.read(chatControllerProvider(bob));

  test('a loaded message shows at once', () async {
    final chat = openChat();
    await settle();

    await chat.reveal(90);

    expect(
      chatState().reveal,
      const MessageReveal(90, status: RevealStatus.shown),
    );
    expect(chatState().reveal!.highlights(90), isTrue);
    expect(chatState().reveal!.highlights(91), isFalse);
  });

  test('loads back to an older message, from the server', () async {
    final chat = openChat();
    await settle();
    expect(chatState().firstSeq, 100 - historyPageSize + 1);

    await chat.reveal(10);

    expect(chatState().reveal?.status, RevealStatus.shown);
    expect(chatState().bySeq, contains(10));
    // The page went back to the first message.
    expect(chatState().seqs.first, 1);
    expect(chatState().hasOlder, isFalse);
  });

  test('waits for the chat to load', () async {
    final hold = session.holdHistory = Completer();
    final chat = openChat();
    // Older than what the latest catch-up cached.
    unawaited(chat.reveal(10));
    await settle();
    expect(chatState().reveal?.status, RevealStatus.loading);

    hold.complete();
    await settle();
    await settle();

    expect(chatState().reveal?.status, RevealStatus.shown);
  });

  test('offline, a message that is not cached is unavailable', () async {
    final chat = openChat();
    await settle();
    session.emitStatus(
      const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
    );

    await chat.reveal(10);

    expect(chatState().reveal?.status, RevealStatus.unavailable);
  });

  test('a deleted message is unavailable', () async {
    // On another device, after the latest catch-up cached it.
    session.recordDeletion(bob, const [SeqRange.single(95)]);
    final chat = openChat();
    await settle();

    await chat.reveal(95);

    expect(chatState().reveal?.status, RevealStatus.unavailable);
  });

  test('the highlight goes after a while', () async {
    final chat = openChat();
    await settle();
    await chat.reveal(99);

    await Future<void>.delayed(
      revealHighlight + const Duration(milliseconds: 50),
    );

    expect(chatState().reveal, isNull);
  });

  group('while the older messages load', () {
    late ChatController chat;

    List<int> seqs(int first, int last) => [
      for (var seq = first; seq <= last; seq++) seq,
    ];

    Iterable<String> olderRequests() =>
        session.calls.where((c) => c.startsWith('history $bob before '));

    /// Messages up to [last] that this device doesn't know of yet.
    void arriveUpTo(int last) => session.histories[bob]!.addAll([
      for (var seq = session.histories[bob]!.length + 1; seq <= last; seq++)
        message(bob, seq),
    ]);

    /// The phone reconnects, and catches up.
    Future<void> reconnect() async {
      session
        ..emitStatus(
          const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
        )
        ..emitStatus(const Connected());
      for (var i = 0; i < 5; i++) {
        await settle();
      }
    }

    /// Asks for message [seq], and keeps its page waiting until the returned
    /// completer lets it through. Only that request waits.
    Future<(Completer<void>, Future<void>)> revealHeld(int seq) async {
      final hold = session.holdHistory = Completer<void>();
      final revealing = chat.reveal(seq);
      await settle();
      expect(olderRequests(), hasLength(1));
      session.holdHistory = null;
      return (hold, revealing);
    }

    setUp(() async {
      chat = openChat();
      await settle();
      expect(chatState().firstSeq, 69);
      session.calls.clear();
    });

    test('more than a page arrives: none is hidden', () async {
      final (hold, revealing) = await revealHeld(10);
      arriveUpTo(150);
      await reconnect();
      expect(chatState().seqs, seqs(119, 150));
      expect(chatState().reveal?.status, RevealStatus.loading);

      hold.complete();
      await revealing;

      expect(
        chatState().reveal,
        const MessageReveal(10, status: RevealStatus.shown),
      );
      expect(chatState().seqs, seqs(1, 150));
      expect(chatState().hasOlder, isFalse);
      expect(chatState().loadingOlder, isFalse);
    });

    test('what is still older can be loaded after it', () async {
      final (hold, revealing) = await revealHeld(60);
      arriveUpTo(150);
      await reconnect();
      hold.complete();
      await revealing;

      expect(chatState().reveal?.status, RevealStatus.shown);
      final first = chatState().firstSeq!;
      expect(first, lessThanOrEqualTo(60));
      expect(chatState().seqs, seqs(first, 150));
      expect(chatState().hasOlder, isTrue);

      while (chatState().hasOlder) {
        await chat.loadOlder();
      }
      expect(chatState().seqs, seqs(1, 150));
    });

    test('the chat starts over more than once: none is hidden', () async {
      final (first, revealing) = await revealHeld(10);
      arriveUpTo(150);
      await reconnect();

      // The page asked for again waits too, and more arrive.
      final second = session.holdHistory = Completer<void>();
      first.complete();
      for (var i = 0; i < 5; i++) {
        await settle();
      }
      expect(chatState().reveal?.status, RevealStatus.loading);
      session.holdHistory = null;
      arriveUpTo(200);
      await reconnect();
      expect(chatState().firstSeq, 169);

      second.complete();
      await revealing;

      expect(chatState().reveal?.status, RevealStatus.shown);
      expect(chatState().seqs, seqs(1, 200));
    });

    test('a push brought more than a page while the app was hidden: none is '
        'hidden', () async {
      final (hold, revealing) = await revealHeld(10);
      final policy = container.read(backgroundPolicyProvider.notifier)
        ..hidden();
      arriveUpTo(150);
      await container
          .read(activeSessionProvider)!
          .history(bob, since: 101, limit: historyPageSize);
      policy.shown();
      for (var i = 0; i < 5; i++) {
        await settle();
      }
      expect(chatState().firstSeq, 119);

      hold.complete();
      await revealing;

      expect(chatState().reveal?.status, RevealStatus.shown);
      expect(chatState().seqs, seqs(1, 150));
    });

    test('a few arrive: the page is kept, and asked for once', () async {
      final (hold, revealing) = await revealHeld(10);
      arriveUpTo(110);
      await reconnect();
      expect(chatState().seqs, seqs(69, 110));

      hold.complete();
      await revealing;

      expect(chatState().reveal?.status, RevealStatus.shown);
      expect(chatState().seqs, seqs(1, 110));
      expect(olderRequests(), hasLength(1));
    });

    test('a live message is kept', () async {
      final (hold, revealing) = await revealHeld(10);
      arriveUpTo(101);
      session.emitMessage(message(bob, 101));
      await settle();
      hold.complete();
      await revealing;

      expect(chatState().reveal?.status, RevealStatus.shown);
      expect(chatState().seqs, seqs(1, 101));
      expect(olderRequests(), hasLength(1));
    });

    test('another message asked for after the chat started over is the one '
        'shown', () async {
      final (hold, revealing) = await revealHeld(10);
      arriveUpTo(150);
      await reconnect();
      await chat.reveal(140);
      expect(chatState().reveal?.seq, 140);

      hold.complete();
      await revealing;

      expect(
        chatState().reveal,
        const MessageReveal(140, status: RevealStatus.shown),
      );
      // Nothing more loads for the one no longer asked for.
      expect(chatState().seqs, seqs(119, 150));
      expect(olderRequests(), hasLength(1));
    });

    test('offline once the chat started over: unavailable, and none is '
        'hidden', () async {
      final (hold, revealing) = await revealHeld(10);
      arriveUpTo(150);
      await reconnect();
      session.emitStatus(
        const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
      );
      hold.complete();
      await revealing;

      expect(chatState().reveal?.status, RevealStatus.unavailable);
      final first = chatState().firstSeq!;
      expect(chatState().seqs, seqs(first, 150));
      expect(chatState().hasOlder, isTrue);

      // It can be had again once the link is back.
      await reconnect();
      await chat.reveal(10);
      expect(chatState().reveal?.status, RevealStatus.shown);
      expect(chatState().seqs, seqs(1, 150));
    });

    test('too far back once the chat started over: unavailable', () async {
      final (hold, revealing) = await revealHeld(10);
      const last = maxRevealSpan + 100;
      arriveUpTo(last);
      await reconnect();
      hold.complete();
      await revealing;

      expect(chatState().reveal?.status, RevealStatus.unavailable);
      expect(chatState().seqs, seqs(last - historyPageSize + 1, last));
      expect(chatState().hasOlder, isTrue);
    });

    test('older ones asked for by scrolling too: none is hidden', () async {
      final (hold, revealing) = await revealHeld(10);
      arriveUpTo(150);
      await reconnect();
      await chat.loadOlder();
      expect(chatState().seqs, seqs(87, 150));

      hold.complete();
      await revealing;

      expect(chatState().reveal?.status, RevealStatus.shown);
      expect(chatState().seqs, seqs(1, 150));
      expect(chatState().loadingOlder, isFalse);
    });

    test('the chat closes: nothing more is asked', () async {
      final (hold, revealing) = await revealHeld(10);
      container.invalidate(chatControllerProvider(bob));
      await settle();
      final asked = olderRequests().length;
      hold.complete();
      await revealing;
      await settle();

      expect(olderRequests(), hasLength(asked));
      expect(chatState().reveal, isNull);
    });
  });
}
