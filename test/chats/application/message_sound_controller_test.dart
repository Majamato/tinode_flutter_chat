import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/message_sound_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/send_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_state.dart';
import 'package:tinode_flutter_chat/src/session/application/background_policy.dart';
import 'package:tinode_flutter_chat/src/voice/application/voice_recorder_controller.dart';

import '../../support/fake_call_media.dart';
import '../../support/fake_message_sound.dart';
import '../../support/fake_tinode_session.dart';
import '../../support/fake_voice_recorder.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

void main() {
  late FakeTinodeSession session;
  late FakeMessageSound sound;
  late ProviderContainer container;
  late ProviderSubscription<ChatState> open;

  /// Runs [body] in fake time with Bob's chat open, caught up, and
  /// [want]ed as the user's access says.
  void run(void Function(FakeAsync async) body, {String want = 'JRWPS'}) =>
      fakeAsync((async) {
        session = FakeTinodeSession(
          chats: [
            chat(bob, name: 'Bob', lastSeq: 3, read: 1, want: want),
            chat(friends, name: 'Friends'),
          ],
          histories: {
            bob: [message(bob, 1), message(bob, 2), message(bob, 3)],
          },
        );
        sound = FakeMessageSound();
        unawaited(
          loggedInContainer(
            session,
            messageSound: () => sound,
            voiceRecorder: FakeVoiceRecorder.new,
            callMedia: FakeCallMediaFactory().call,
          ).then((c) => container = c),
        );
        async.flushMicrotasks();
        container
          ..listen(chatListControllerProvider, (_, _) {})
          ..listen(callControllerProvider, (_, _) {});
        open = container.listen(chatControllerProvider(bob), (_, _) {});
        async.elapse(const Duration(milliseconds: 10));
        body(async);
      });

  void arrives(FakeAsync async, DataMessage message) {
    session.emitMessage(message);
    async.elapse(const Duration(milliseconds: 10));
  }

  test('a message that arrives in the open chat sounds', () {
    run((async) {
      expect(sound.played, 0, reason: 'the history is no news');
      arrives(async, message(bob, 4));
      expect(sound.played, 1);
    });
  });

  test('in a muted chat too', () {
    run(want: 'JRWS', (async) {
      expect(container.read(chatSummaryProvider(bob))?.muted, isTrue);
      arrives(async, message(bob, 4));
      expect(sound.played, 1);
    });
  });

  test('a burst sounds once a second', () {
    run((async) {
      arrives(async, message(bob, 4));
      arrives(async, message(bob, 5));
      arrives(async, message(bob, 6));
      expect(sound.played, 1);

      async.elapse(messageSoundInterval);
      arrives(async, message(bob, 7));
      expect(sound.played, 2);
    });
  });

  group('silent for', () {
    test('a message from another device of the user', () {
      run((async) {
        arrives(async, message(bob, 4, from: alice));
        expect(sound.played, 0);
      });
    });

    test('a message the user sends', () {
      run((async) {
        unawaited(
          container.read(sendControllerProvider(bob).notifier).send('Hi'),
        );
        async.elapse(const Duration(milliseconds: 10));
        expect(container.read(chatControllerProvider(bob)).lastSeq, 4);
        expect(sound.played, 0);
      });
    });

    test('a message of another chat', () {
      run((async) {
        arrives(async, message(friends, 1));
        expect(sound.played, 0);
      });
    });

    test('a call and what becomes of it', () {
      run((async) {
        arrives(async, callUpdate(bob, 5, 4, CallState.missed));
        expect(sound.played, 0);

        arrives(async, callMessage(bob, 6));
        async.elapse(const Duration(minutes: 2));
        expect(sound.played, 0);
      });
    });

    test('an edited message', () {
      run((async) {
        arrives(
          async,
          DataMessage(
            topic: bob,
            seq: 4,
            from: bob,
            time: at(4),
            head: const MessageHead(replaces: ':3'),
            content: const PlainText('edited'),
          ),
        );
        expect(sound.played, 0);
      });
    });

    test('messages fetched after a reconnect', () {
      run((async) {
        session
          ..histories[bob]!.add(message(bob, 4))
          ..emitStatus(const Connected());
        async.elapse(const Duration(milliseconds: 10));
        expect(container.read(chatControllerProvider(bob)).lastSeq, 4);
        expect(sound.played, 0);
      });
    });
  });

  test('silent while the app is hidden', () {
    run((async) {
      final policy = container.read(backgroundPolicyProvider.notifier)
        ..hidden();
      arrives(async, message(bob, 4));
      expect(sound.played, 0);

      policy.shown();
      async.elapse(const Duration(milliseconds: 10));
      expect(sound.played, 0, reason: 'the user sees it now');
      arrives(async, message(bob, 5));
      expect(sound.played, 1);
    });
  });

  test('silent during a call', () {
    run((async) {
      unawaited(
        container
            .read(callControllerProvider.notifier)
            .start(bob, audioOnly: true),
      );
      async.elapse(const Duration(milliseconds: 10));
      expect(container.read(callControllerProvider), isNotNull);
      arrives(async, message(bob, 9));
      expect(sound.played, 0);
    });
  });

  test('silent while a voice message is recorded', () {
    run((async) {
      container.listen(voiceRecorderControllerProvider(bob), (_, _) {});
      final recorder = container.read(
        voiceRecorderControllerProvider(bob).notifier,
      );
      unawaited(recorder.start());
      async.elapse(const Duration(milliseconds: 10));
      arrives(async, message(bob, 4));
      expect(sound.played, 0);

      unawaited(recorder.cancel());
      async.elapse(const Duration(milliseconds: 10));
      arrives(async, message(bob, 5));
      expect(sound.played, 1);
    });
  });

  test('silent once the chat is closed', () {
    run((async) {
      open.close();
      async.elapse(const Duration(milliseconds: 10));
      arrives(async, message(bob, 4));
      expect(sound.played, 0);
    });
  });

  test('the player goes with the container', () {
    run((async) {
      arrives(async, message(bob, 4));
      container.dispose();
      expect(sound.disposed, isTrue);
    });
  });
}
