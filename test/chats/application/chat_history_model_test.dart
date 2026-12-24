import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_state.dart';
import 'package:tinode_flutter_chat/src/chats/domain/message_reveal.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

const seeds = 150;
const stepsPerSeed = 40;

/// Random use of one open chat: messages asked for from the search, older
/// ones by scrolling, the link going and coming back, new messages, and
/// requests that take their time. No message is ever deleted here, so the
/// chat may never show two messages without the ones between them, at any
/// moment.
///
/// A failure names its seed, and its steps replay exactly from that seed.
void main() {
  for (var seed = 0; seed < seeds; seed++) {
    test('seed $seed', () async {
      final random = Random(seed);
      final steps = <String>[];
      String reason() => 'seed $seed, after:\n  ${steps.join('\n  ')}';

      var last = 40 + random.nextInt(200);
      final history = [for (var seq = 1; seq <= last; seq++) message(bob, seq)];
      final session = FakeTinodeSession(
        chats: [chat(bob, name: 'Bob', lastSeq: last, lastMessageAt: at(1))],
        histories: {bob: history},
      );
      final container = await loggedInContainer(session)
        ..listen(chatListControllerProvider, (_, _) {});
      await settle();

      void expectNoHole(ChatState chat) {
        if (chat.seqs.isEmpty) {
          return;
        }
        expect(
          chat.seqs.length,
          chat.seqs.last - chat.seqs.first + 1,
          reason: 'hidden messages, ${reason()}',
        );
      }

      container.listen(
        chatControllerProvider(bob),
        (_, chat) => expectNoHole(chat),
      );
      ChatState chatState() => container.read(chatControllerProvider(bob));
      final controller = container.read(chatControllerProvider(bob).notifier);

      Future<void> settleAll() async {
        for (var i = 0; i < 6; i++) {
          await settle();
        }
      }

      await settleAll();

      var online = true;
      final held = <Completer<void>>[];
      final running = <Future<void>>[];

      for (var i = 0; i < stepsPerSeed; i++) {
        switch (random.nextInt(8)) {
          case 0 || 1:
            final seq = 1 + random.nextInt(last);
            steps.add('reveal $seq');
            running.add(controller.reveal(seq));
          case 2:
            steps.add('scroll up');
            running.add(controller.loadOlder());
          case 3:
            steps.add('requests wait from here on');
            held.add(session.holdHistory = Completer<void>());
          case 4:
            steps.add('new requests go through');
            session.holdHistory = null;
          case 5 when held.isNotEmpty:
            final hold = held.removeAt(random.nextInt(held.length));
            if (identical(session.holdHistory, hold)) {
              session.holdHistory = null;
            }
            steps.add('waiting requests go through');
            hold.complete();
          case 6:
            online = !online;
            steps.add(online ? 'online' : 'offline');
            session.emitStatus(
              online
                  ? const Connected()
                  : const Reconnecting(
                      attempt: 1,
                      retryIn: Duration(seconds: 1),
                    ),
            );
          case _ when online && held.isEmpty:
            last++;
            steps.add('message $last arrives');
            history.add(message(bob, last));
            session.emitMessage(history.last);
          case _ when !online:
            // From one to a few pages.
            final count = 1 + random.nextInt(3 * historyPageSize);
            steps.add('$count missed');
            history.addAll([
              for (var n = 1; n <= count; n++) message(bob, last + n),
            ]);
            last += count;
          case _:
            break;
        }
        if (random.nextBool()) {
          await settleAll();
        } else {
          await settle();
        }
      }

      // Everything answers, and the link is back.
      steps.add('all answered');
      session.holdHistory = null;
      for (final hold in held) {
        hold.complete();
      }
      await Future.wait(running);
      session.emitStatus(const Connected());
      await settleAll();
      await settleAll();

      expect(chatState().seqs.last, last, reason: reason());
      expect(chatState().loadingOlder, isFalse, reason: reason());
      expect(
        chatState().reveal?.status,
        isNot(RevealStatus.loading),
        reason: reason(),
      );

      // Every message can be reached.
      for (var page = 0; chatState().hasOlder; page++) {
        expect(page, lessThan(50), reason: 'never ends, ${reason()}');
        await controller.loadOlder();
      }
      expect(chatState().seqs.first, 1, reason: reason());
      expect(chatState().seqs.length, last, reason: reason());

      // And shown when asked for.
      final wanted = 1 + random.nextInt(last);
      await controller.reveal(wanted);
      expect(
        chatState().reveal,
        MessageReveal(wanted, status: RevealStatus.shown),
        reason: reason(),
      );
    });
  }
}
