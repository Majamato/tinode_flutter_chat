import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_controller.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_minimized.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_push_handler.dart';
import 'package:tinode_flutter_chat/src/calls/domain/active_call.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_failure.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_media.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_tones.dart';
import 'package:tinode_flutter_chat/src/calls/domain/system_calls.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/session/application/session_controller.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_chat_features.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_credentials.dart';

import '../../support/fake_call_media.dart';
import '../../support/fake_call_tones.dart';
import '../../support/fake_system_calls.dart';
import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

/// Bob's call [seq] to alice, as alice's session sees it.
DataMessage invite(int seq, {String topic = bob, bool audioOnly = false}) =>
    DataMessage(
      topic: topic,
      seq: seq,
      from: topic,
      time: at(seq),
      head: MessageHead(callState: CallState.started, audioOnly: audioOnly),
      content: DraftyContent(Drafty.videoCall(audioOnly: audioOnly)),
    );

/// The server's update [seq] to call [target] in bob's chat.
DataMessage update(int seq, int target, CallState state, {String? from}) =>
    DataMessage(
      topic: bob,
      seq: seq,
      from: from ?? bob,
      time: at(seq),
      head: MessageHead(replaces: ':$target', callState: state),
      content: DraftyContent(Drafty.videoCall()),
    );

InfoMessage callInfo(CallEvent event, int seq, {Json? payload}) => InfoMessage(
  topic: bob,
  event: InfoEvent.call,
  from: bob,
  seq: seq,
  callEvent: event,
  payload: payload,
);

void main() {
  late FakeTinodeSession session;
  late FakeCallMediaFactory media;
  late FakeSystemCalls system;
  late FakeCallTones tones;
  late ProviderContainer container;

  ActiveCall? call() => container.read(callControllerProvider);
  CallController controller() =>
      container.read(callControllerProvider.notifier);

  Future<void> setUpCalls({
    HostIceServers? iceServers,
    TinodeChatFeatures features = const TinodeChatFeatures(),
  }) async {
    container =
        await loggedInContainer(
            session,
            iceServers: iceServers,
            callMedia: media.call,
            systemCalls: system,
            callTones: tones,
            features: features,
          )
          ..listen(callControllerProvider, (_, _) {});
  }

  setUp(() async {
    session = FakeTinodeSession(chats: [chat(bob, name: 'Bob')]);
    media = FakeCallMediaFactory();
    system = FakeSystemCalls();
    tones = FakeCallTones();
    await setUpCalls();
  });

  group('the caller hears', () {
    Future<void> place({bool audioOnly = true}) async {
      await controller().start(bob, audioOnly: audioOnly);
      await settle();
    }

    test('one sound while the app tries, another once it rings', () async {
      await place();
      expect(tones.playing, CallTone.trying);

      session.emitInfo(callInfo(CallEvent.ringing, 1));
      expect(tones.playing, CallTone.ringing);

      session.emitInfo(callInfo(CallEvent.accept, 1));
      expect(tones.playing, isNull);
      await settle();
      media.last.emitLink(CallLinkState.connected);
      controller().hangUp();
      expect(tones.log, [CallTone.trying, CallTone.ringing, null]);
    });

    test('nothing until the system gave the call its audio', () async {
      system.holdPlaced = Completer();
      await place();
      session.emitInfo(callInfo(CallEvent.ringing, 1));
      expect(tones.playing, isNull);

      system.holdPlaced!.complete();
      await settle();
      expect(tones.playing, CallTone.ringing);
    });

    test('nothing when the call ends before it got its audio', () async {
      system.holdPlaced = Completer();
      await place();
      controller().hangUp();
      system.holdPlaced!.complete();
      await settle();

      expect(tones.log.nonNulls, isEmpty);
    });

    test('silence after hanging up, a decline or a lost link', () async {
      final ends = <void Function()>[
        () => controller().hangUp(),
        () => session.emitInfo(callInfo(CallEvent.hangUp, call()!.seq!)),
        () => session.emitStatus(const Disconnected()),
      ];
      for (final end in ends) {
        await place();
        expect(tones.playing, CallTone.trying);
        end();
        expect(tones.playing, isNull);
      }
    });

    test('silence once the user is logged out', () async {
      await place();
      container.dispose();
      expect(tones.playing, isNull);
    });

    test('nothing for a call to the user', () async {
      session.emitMessage(invite(1));
      await settle();
      expect(call()!.stage, CallStage.incoming);
      await controller().accept();

      expect(tones.log.nonNulls, isEmpty);
    });

    test(
      'a video call on the loudspeaker, unless there are headphones',
      () async {
        await place(audioOnly: false);

        expect(media.last.log, ['open video', 'speaker unless headphones']);
      },
    );
  });

  group('an outgoing call', () {
    test('rings, connects through offer and answer, and hangs up', () async {
      await controller().start(bob, audioOnly: false);
      expect(
        session.calls,
        containsAllInOrder(['attach usrBob', 'startCall usrBob video']),
      );
      expect(call()!.stage, CallStage.calling);
      expect(call()!.seq, 1);
      expect(call()!.localStream, media.last.local);
      expect(await media.last.iceServers, session.serverInfo.iceServers);

      session.emitInfo(callInfo(CallEvent.ringing, 1));
      expect(call()!.stage, CallStage.ringing);

      session.emitInfo(callInfo(CallEvent.accept, 1));
      await settle();
      expect(call()!.stage, CallStage.connecting);
      expect(session.calls.last, 'call usrBob 1 offer');
      expect(session.callPayloads.last, {
        'type': 'offer',
        'sdp': 'local offer',
      });

      // The peer's paths wait for its answer.
      session.emitInfo(
        callInfo(
          CallEvent.iceCandidate,
          1,
          payload: const IceCandidate(candidate: 'early').toJson(),
        ),
      );
      await settle();
      expect(media.last.log, isNot(contains('candidate early')));
      session.emitInfo(
        callInfo(
          CallEvent.answer,
          1,
          payload: const CallDescription(
            type: 'answer',
            sdp: 'peer answer',
          ).toJson(),
        ),
      );
      await settle();
      expect(
        media.last.log,
        containsAllInOrder(['acceptAnswer peer answer', 'candidate early']),
      );

      media.last.emitCandidate('mine');
      expect(session.calls.last, 'call usrBob 1 iceCandidate');
      expect(session.callPayloads.last?['candidate'], 'mine');

      media.last
        ..emitRemote()
        ..emitLink(CallLinkState.connected);
      await settle();
      expect(call()!.stage, CallStage.connected);
      expect(call()!.remoteStream, media.last.remote);
      expect(
        media.last.log,
        contains('speaker unless headphones'),
        reason: 'video plays aloud, but never over headphones',
      );
      expect(media.last.log, isNot(contains('speaker on')));

      controller().hangUp();
      await settle();
      expect(session.calls, contains('call usrBob 1 hangUp'));
      expect(call()!.stage, CallStage.ended);
      expect(call()!.failure, isNull);
      expect(media.last.isClosed, isTrue);
      expect(session.attachCount(bob), 0);
    });

    test('a refused microphone ends it before it reaches the peer', () async {
      media.failOpen = const CallMediaException(permissionDenied: true);

      await controller().start(bob, audioOnly: true);

      expect(call()!.failure, CallFailure.permissionDenied);
      expect(session.calls, isNot(contains(startsWith('startCall'))));
      expect(session.attachCount(bob), 0);
    });

    test('a chat already in a call is busy', () async {
      session.failStartCall = const ServerException(486, 'busy here');

      await controller().start(bob, audioOnly: true);
      await settle();

      expect(call()!.failure, CallFailure.busy);
      expect(session.attachCount(bob), 0);
    });

    test("ends on the server's hang-up, which has no sender", () async {
      await controller().start(bob, audioOnly: true);

      session.emitInfo(
        const InfoMessage(
          topic: bob,
          event: InfoEvent.call,
          seq: 1,
          callEvent: CallEvent.hangUp,
        ),
      );

      expect(call()!.stage, CallStage.ended);
      expect(session.calls, isNot(contains('call usrBob 1 hangUp')));
    });

    test('ends when the server records the call as over', () async {
      await controller().start(bob, audioOnly: true);

      session.emitMessage(update(2, 1, CallState.missed, from: alice));

      expect(call()!.stage, CallStage.ended);
    });

    test('a hang-up while publishing still reaches the peer', () async {
      session.holdStartCall = Completer();
      final publishing = controller().start(bob, audioOnly: true);
      await settle();
      controller().hangUp();
      session.holdStartCall!.complete();
      await publishing;

      expect(session.calls, contains('call usrBob 1 hangUp'));
      expect(call()!.stage, CallStage.ended);
    });

    test('a link that fails before all paths arrived goes on', () {
      fakeAsync((async) {
        session = FakeTinodeSession(chats: [chat(bob)]);
        unawaited(setUpCalls());
        async.flushMicrotasks();
        unawaited(controller().start(bob, audioOnly: true));
        async.flushMicrotasks();
        session.emitInfo(callInfo(CallEvent.accept, 1));
        async.flushMicrotasks();

        // A TURN server refuses the peer's private addresses at once, and
        // WebRTC has nothing left to try until the public ones arrive.
        for (var i = 0; i < 2; i++) {
          media.last
            ..emitLink(CallLinkState.connecting)
            ..emitLink(CallLinkState.failed);
        }
        async.flushMicrotasks();
        expect(call()!.stage, CallStage.connecting);

        media.last
          ..emitLink(CallLinkState.connecting)
          ..emitLink(CallLinkState.connected);
        async.elapse(const Duration(minutes: 1));
        expect(call()!.stage, CallStage.connected);
      });
    });

    test('a link that keeps failing hangs up', () {
      fakeAsync((async) {
        session = FakeTinodeSession(chats: [chat(bob)]);
        unawaited(setUpCalls());
        async.flushMicrotasks();
        unawaited(controller().start(bob, audioOnly: true));
        async.flushMicrotasks();
        session.emitInfo(callInfo(CallEvent.accept, 1));
        async.flushMicrotasks();

        media.last.emitLink(CallLinkState.failed);
        async.elapse(callFailedLinkGrace - const Duration(milliseconds: 1));
        expect(call()!.stage, CallStage.connecting);

        async.elapse(const Duration(milliseconds: 1));
        expect(call()!.failure, CallFailure.mediaFailed);
        expect(session.calls, contains('call usrBob 1 hangUp'));
      });
    });

    test('a dropped link reconnects without ending the call', () async {
      await controller().start(bob, audioOnly: true);
      media.last.emitLink(CallLinkState.disconnected);
      expect(call()!.reconnecting, isFalse, reason: 'not connected yet');

      media.last.emitLink(CallLinkState.connected);
      final connectedAt = call()!.connectedAt;
      media.last.emitLink(CallLinkState.disconnected);
      expect(call()!.stage, CallStage.connected);
      expect(call()!.reconnecting, isTrue);
      expect(session.calls, isNot(contains('call usrBob 1 hangUp')));

      media.last.emitLink(CallLinkState.connected);
      expect(call()!.reconnecting, isFalse);
      expect(call()!.connectedAt, connectedAt, reason: 'the same call');

      media.last
        ..emitLink(CallLinkState.disconnected)
        ..emitLink(CallLinkState.failed);
      expect(call()!.stage, CallStage.ended);
      expect(call()!.failure, CallFailure.callLost);
      expect(session.calls, contains('call usrBob 1 hangUp'));
    });

    test('a link that stays down ends the call as lost, in time', () {
      fakeAsync((async) {
        unawaited(controller().start(bob, audioOnly: true));
        async.flushMicrotasks();
        media.last.emitLink(CallLinkState.connected);

        // Back in time: the call goes on.
        media.last.emitLink(CallLinkState.disconnected);
        async.elapse(callReconnectTimeout - const Duration(seconds: 1));
        media.last.emitLink(CallLinkState.connected);
        async.elapse(const Duration(seconds: 5));
        expect(call()!.stage, CallStage.connected);

        // Down for good: lost, and the peer is told.
        media.last.emitLink(CallLinkState.disconnected);
        async.elapse(callReconnectTimeout);
        expect(call()!.stage, CallStage.ended);
        expect(call()!.failure, CallFailure.callLost);
        expect(session.calls, contains('call usrBob 1 hangUp'));

        // A lost call stays up longer, to call again.
        async.elapse(callEndedLinger);
        expect(call(), isNotNull);
        async.elapse(callLostLinger);
        expect(call(), isNull);
      });
    });

    test('a lost call can be called again, or closed', () async {
      await controller().start(bob, audioOnly: true);
      media.last
        ..emitLink(CallLinkState.connected)
        ..emitLink(CallLinkState.failed);
      expect(call()!.failure, CallFailure.callLost);

      await controller().callAgain();
      expect(call()!.stage, CallStage.calling);
      expect(call()!.audioOnly, isTrue);
      expect(
        session.calls.where((c) => c == 'startCall usrBob audio'),
        hasLength(2),
      );

      controller()
        ..hangUp()
        ..closeEnded();
      expect(call(), isNull);
    });

    test('each call starts full screen; an ended one stays minimized', () {
      fakeAsync((async) {
        container.listen(callMinimizedProvider, (_, _) {});
        bool minimized() => container.read(callMinimizedProvider);

        unawaited(controller().start(bob, audioOnly: true));
        async.flushMicrotasks();
        container.read(callMinimizedProvider.notifier).minimize();
        expect(minimized(), isTrue);

        controller().hangUp();
        expect(minimized(), isTrue, reason: 'the bar shows the end');

        // A new call before the old one goes: full screen again.
        unawaited(controller().start(bob, audioOnly: true));
        async.flushMicrotasks();
        expect(minimized(), isFalse);

        container.read(callMinimizedProvider.notifier).minimize();
        controller().hangUp();
        async.elapse(callEndedLinger);
        expect(call(), isNull);
        expect(minimized(), isFalse);
      });
    });

    test('switching cameras runs one swap at a time', () {
      fakeAsync((async) {
        unawaited(controller().start(bob, audioOnly: false));
        async.flushMicrotasks();
        final hold = media.last.holdSwitch = Completer<void>();

        unawaited(controller().switchCamera());
        async.flushMicrotasks();
        expect(call()!.switchingCamera, isTrue);
        expect(call()!.frontCamera, isTrue, reason: 'not swapped yet');

        // A second tap during the swap doesn't reach the media.
        unawaited(controller().switchCamera());
        async.flushMicrotasks();
        expect(media.last.log.where((l) => l == 'switchCamera'), hasLength(1));

        hold.complete();
        async.flushMicrotasks();
        expect(call()!.frontCamera, isFalse, reason: 'what the media says');
        expect(call()!.switchingCamera, isFalse);

        // A hang-up during a swap ignores its late answer.
        final late = media.last.holdSwitch = Completer<void>();
        unawaited(controller().switchCamera());
        async.flushMicrotasks();
        controller().hangUp();
        late.complete();
        async.flushMicrotasks();
        expect(call()!.isOver, isTrue);
        expect(call()!.frontCamera, isFalse);
        async.elapse(callEndedLinger);
      });
    });

    test('a voice call leaves the loudspeaker off, on the phone too', () async {
      await controller().start(bob, audioOnly: true);

      // The phone may start on the loudspeaker, or keep the last call's.
      expect(media.last.log, ['open audio', 'speaker off']);
      expect(call()!.speakerOn, isFalse);

      await controller().toggleSpeaker();
      media.last.emitLink(CallLinkState.connected);
      await settle();
      expect(media.last.log.last, 'speaker on', reason: 'connecting keeps it');
      expect(call()!.speakerOn, isTrue);
    });

    test('the speaker chosen while the microphone opens is kept', () async {
      final hold = media.holdOpen = Completer<void>();
      final started = controller().start(bob, audioOnly: true);
      await settle();
      await controller().toggleSpeaker();
      hold.complete();
      await started;

      expect(media.last.log.last, 'speaker on');
      expect(call()!.speakerOn, isTrue);
    });

    test('the controls reach the media', () async {
      await controller().start(bob, audioOnly: false);

      controller()
        ..toggleMicrophone()
        ..toggleCamera();
      await controller().switchCamera();
      await controller().toggleSpeaker();

      expect(
        media.last.log,
        containsAllInOrder([
          'mic off',
          'camera off',
          'switchCamera',
          'speaker on',
        ]),
      );
      expect(call()!.micOn, isFalse);
      expect(call()!.cameraOn, isFalse);
      expect(call()!.frontCamera, isFalse);
      expect(call()!.speakerOn, isTrue);
    });
  });

  group('an incoming call', () {
    test('rings when it arrives in an attached chat', () async {
      session.emitMessage(invite(4, audioOnly: true));
      await settle();

      expect(
        call(),
        isA<ActiveCall>()
            .having((c) => c.stage, 'stage', CallStage.incoming)
            .having((c) => c.seq, 'seq', 4)
            .having((c) => c.audioOnly, 'audioOnly', isTrue),
      );
      expect(
        session.calls,
        containsAllInOrder(['attach usrBob', 'call usrBob 4 ringing']),
      );
      expect(session.attachCount(bob), 1);
    });

    test('rings from another chat after checking its new message', () async {
      session.histories[bob] = [invite(4)];

      session.emitPresence(
        const PresMessage(
          topic: 'me',
          event: PresenceEvent.message,
          source: bob,
          seq: 4,
        ),
      );
      await settle();

      expect(call()!.stage, CallStage.incoming);
      expect(
        session.calls,
        containsAllInOrder([
          'attach usrBob',
          'history usrBob since 4',
          'call usrBob 4 ringing',
        ]),
      );
      expect(session.attachCount(bob), 1);
    });

    test('a call that already ended does not ring', () async {
      session.histories[bob] = [invite(4), update(5, 4, CallState.missed)];

      session.emitPresence(
        const PresMessage(
          topic: 'me',
          event: PresenceEvent.message,
          source: bob,
          seq: 4,
        ),
      );
      await settle();

      expect(call(), isNull);
      expect(session.attachCount(bob), 0);
    });

    test('accepting a voice call leaves the loudspeaker off', () async {
      session.emitMessage(invite(4, audioOnly: true));
      await settle();
      await controller().accept();

      expect(media.last.log, ['open audio', 'speaker off']);
    });

    test('accepting opens the media and answers the offer', () async {
      session.emitMessage(invite(4));
      await settle();

      await controller().accept();
      expect(media.last.log, ['open video']);
      expect(session.calls.last, 'call usrBob 4 accept');
      expect(call()!.acceptedHere, isTrue);

      session.emitInfo(
        callInfo(
          CallEvent.offer,
          4,
          payload: const CallDescription(
            type: 'offer',
            sdp: 'peer offer',
          ).toJson(),
        ),
      );
      await settle();
      expect(media.last.log, contains('answer peer offer'));
      expect(session.calls.last, 'call usrBob 4 answer');
      expect(session.callPayloads.last, {
        'type': 'answer',
        'sdp': 'local answer',
      });
    });

    test('declining hangs up and lets the chat go', () async {
      session.emitMessage(invite(4));
      await settle();

      controller().decline();
      await settle();

      expect(session.calls.last, 'detach usrBob');
      expect(session.calls, contains('call usrBob 4 hangUp'));
      expect(session.attachCount(bob), 0);
    });

    test('stops ringing when another device takes it', () async {
      session.emitMessage(invite(4));
      await settle();

      session.emitInfo(
        const InfoMessage(
          topic: 'me',
          event: InfoEvent.call,
          from: alice,
          source: bob,
          seq: 4,
          callEvent: CallEvent.accept,
        ),
      );
      await settle();

      expect(call(), isNull);
      expect(session.attachCount(bob), 0);
    });

    test('stops ringing when the update says it was accepted', () async {
      session.emitMessage(invite(4));
      await settle();

      session.emitMessage(update(5, 4, CallState.accepted));

      expect(call(), isNull);
    });

    test('a second call while in one is declined', () async {
      await controller().start(bob, audioOnly: true);

      session.emitMessage(invite(7, topic: carol));

      expect(session.calls.last, 'call usrCarol 7 hangUp');
      expect(call()!.topic, bob);
    });

    test('the same call seen twice rings once', () async {
      session
        ..emitMessage(invite(4))
        ..emitMessage(invite(4));
      await settle();

      expect(session.calls.where((c) => c.endsWith('ringing')), hasLength(1));
    });
  });

  group('a call placed while this device was offline', () {
    /// How often the server was asked whether call 2 still waits.
    int asked() =>
        session.calls.where((c) => c == 'history usrBob since 2').length;

    /// The link comes back after bob wrote and called, [ago].
    Future<void> comeBack(
      List<DataMessage> Function(DateTime time) missed, {
      Duration ago = const Duration(seconds: 5),
    }) async {
      container.listen(chatListControllerProvider, (_, _) {});
      await settle();
      session.emitStatus(
        const Reconnecting(attempt: 1, retryIn: Duration.zero),
      );
      final messages = missed(DateTime.now().subtract(ago));
      session.histories[bob] = messages;
      session.chats
        ..clear()
        ..add(chat(bob, name: 'Bob', lastSeq: messages.last.seq));
      session.calls.clear();
      session.emitStatus(const Connected());
      for (var i = 0; i < 5; i++) {
        await settle();
      }
    }

    test('rings if it still waits', () async {
      await comeBack(
        (time) => [
          message(bob, 1, time: time),
          callMessage(bob, 2, audioOnly: true, time: time),
          message(bob, 3, time: time),
        ],
      );

      expect(
        call(),
        isA<ActiveCall>()
            .having((c) => c.stage, 'stage', CallStage.incoming)
            .having((c) => c.seq, 'seq', 2)
            .having((c) => c.audioOnly, 'audioOnly', isTrue),
      );
      expect(session.calls, contains('call usrBob 2 ringing'));
      expect(asked(), 1);
      expect(session.attachCount(bob), 1);
    });

    test('does not ring once it is over', () async {
      await comeBack(
        (time) => [
          callMessage(bob, 2, time: time),
          callUpdate(bob, 3, 2, CallState.missed),
        ],
      );

      expect(call(), isNull);
      expect(asked(), 0);
    });

    test('does not ring when the server gave up on it long ago', () async {
      await comeBack(
        (time) => [callMessage(bob, 2, time: time)],
        ago: callPushLifetime,
      );

      expect(call(), isNull);
      expect(asked(), 0);
    });

    test("a call from the user's other device does not ring", () async {
      await comeBack((time) => [callMessage(bob, 2, from: alice, time: time)]);

      expect(call(), isNull);
      expect(asked(), 0);
    });

    test('declined, it does not ring again before the server '
        'records it', () async {
      await comeBack((time) => [callMessage(bob, 2, time: time)]);
      controller()
        ..decline()
        ..closeEnded();
      await settle();

      // Any change of the chat meanwhile, e.g. another message.
      session.histories[bob]!.add(message(bob, 3));
      session.emitMessage(message(bob, 3));
      await settle();
      await settle();

      expect(call(), isNull);
      expect(
        session.calls.where((c) => c == 'call usrBob 2 ringing'),
        hasLength(1),
      );
    });

    test('a kind the host turned off is asked about once, not for '
        'good', () async {
      session = FakeTinodeSession(chats: [chat(bob, name: 'Bob')]);
      await setUpCalls(features: const TinodeChatFeatures(videoCalls: false));
      await comeBack((time) => [callMessage(bob, 2, time: time)]);

      expect(call(), isNull);
      expect(asked(), 1);
      expect(session.attachCount(bob), 0);
    });
  });

  test('a dropped connection ends the call', () async {
    await controller().start(bob, audioOnly: true);

    session.emitStatus(const Reconnecting(attempt: 1, retryIn: Duration.zero));

    expect(call()!.failure, CallFailure.connectionLost);
  });

  group('a ringing call whose link drops', () {
    Future<void> settled() async {
      for (var i = 0; i < 4; i++) {
        await settle();
      }
    }

    setUp(() async {
      session.histories[bob] = [invite(4)];
      session.emitMessage(invite(4));
      await settle();
      session
        ..emitStatus(const Reconnecting(attempt: 1, retryIn: Duration.zero))
        ..calls.clear();
    });

    test('goes on ringing if it still waits once back', () async {
      expect(call()!.stage, CallStage.incoming);

      session.emitStatus(const Connected());
      await settled();

      expect(call()!.stage, CallStage.incoming);
      expect(session.calls, contains('history usrBob since 4'));
      expect(session.calls.last, 'call usrBob 4 ringing');
      expect(system.ringing, hasLength(1));

      await controller().accept();
      expect(session.calls.last, 'call usrBob 4 accept');
    });

    test('stops, as missed, if it ended meanwhile', () async {
      session.histories[bob]!.add(update(5, 4, CallState.missed));
      session.emitStatus(const Connected());
      await settled();

      expect(call()!.stage, CallStage.ended);
      expect(call()!.failure, isNull);
      expect(system.ringing, isEmpty);
      expect(session.attachCount(bob), 0);
    });

    test('goes away if another device took it meanwhile', () async {
      session.histories[bob]!.add(update(5, 4, CallState.accepted));
      session.emitStatus(const Connected());
      await settled();

      expect(call(), isNull);
      expect(session.attachCount(bob), 0);
    });

    test('goes on through a second drop', () async {
      final hold = session.holdHistory = Completer<void>();
      session.emitStatus(const Connected());
      await settle();
      session.emitStatus(
        const Reconnecting(attempt: 1, retryIn: Duration.zero),
      );
      hold.complete();
      await settled();
      expect(call()!.stage, CallStage.incoming);

      session.emitStatus(const Connected());
      await settled();
      expect(session.calls.last, 'call usrBob 4 ringing');
    });

    test('accepted meanwhile, tells the caller once back', () async {
      final accepting = controller().accept();
      await settle();
      expect(call()!.stage, CallStage.connecting);
      expect(session.calls, isNot(contains('call usrBob 4 accept')));

      session.emitStatus(const Connected());
      await accepting;
      expect(session.calls.last, 'call usrBob 4 accept');

      controller().hangUp();
      await settled();
      expect(session.attachCount(bob), 0);
    });

    test('declined meanwhile, tells the caller once back', () async {
      controller().decline();
      expect(call()!.stage, CallStage.ended);

      session.emitStatus(const Connected());
      await settled();
      expect(session.calls, contains('call usrBob 4 hangUp'));
    });
  });

  test('a call whose link drops while its chat attaches is attached once '
      'when back', () async {
    session
      ..histories[bob] = [invite(4)]
      ..refuseAttach.add(bob)
      ..emitMessage(invite(4));
    await settle();
    expect(session.attachCount(bob), 0);
    session
      ..refuseAttach.clear()
      ..emitStatus(const Reconnecting(attempt: 1, retryIn: Duration.zero));

    final accepting = controller().accept();
    session.emitStatus(const Connected());
    await accepting;
    expect(session.calls.last, 'call usrBob 4 accept');
    expect(session.attachCount(bob), 1);

    controller().hangUp();
    await settle();
    expect(session.attachCount(bob), 0);
  });

  group('timers', () {
    test('an unanswered call gives up after the call timeout', () {
      fakeAsync((async) {
        session = FakeTinodeSession(chats: [chat(bob)]);
        unawaited(setUpCalls());
        async.flushMicrotasks();
        unawaited(controller().start(bob, audioOnly: true));
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 34));
        expect(call()!.stage, CallStage.calling);

        async.elapse(const Duration(seconds: 2));
        expect(call()!.stage, CallStage.ended);
        expect(session.calls, contains('call usrBob 1 hangUp'));

        async.elapse(callEndedLinger);
        expect(call(), isNull);
      });
    });

    test('a call accepted late has the whole time to connect', () {
      fakeAsync((async) {
        session = FakeTinodeSession(chats: [chat(bob)]);
        unawaited(setUpCalls());
        async.flushMicrotasks();
        unawaited(controller().start(bob, audioOnly: true));
        async.elapse(const Duration(seconds: 29));
        session.emitInfo(callInfo(CallEvent.accept, 1));

        async.elapse(const Duration(seconds: 34));
        expect(call()!.stage, CallStage.connecting);

        async.elapse(const Duration(seconds: 2));
        expect(call()!.failure, CallFailure.mediaFailed);
      });
    });

    test('a ringing call accepted late has it too', () {
      fakeAsync((async) {
        session = FakeTinodeSession(chats: [chat(bob)]);
        unawaited(setUpCalls());
        async.flushMicrotasks();
        session.emitMessage(invite(4));
        async.elapse(const Duration(seconds: 29));
        unawaited(controller().accept());

        async.elapse(const Duration(seconds: 34));
        expect(call()!.stage, CallStage.connecting);

        async.elapse(const Duration(seconds: 2));
        expect(call()!.failure, CallFailure.mediaFailed);
      });
    });

    test('a connected call has no timeout', () {
      fakeAsync((async) {
        session = FakeTinodeSession(chats: [chat(bob)]);
        unawaited(setUpCalls());
        async.flushMicrotasks();
        unawaited(controller().start(bob, audioOnly: true));
        async.flushMicrotasks();
        media.last.emitLink(CallLinkState.connected);

        async.elapse(const Duration(minutes: 5));
        expect(call()!.stage, CallStage.connected);
      });
    });
  });

  group("the host's ICE servers", () {
    const relay = IceServer(urls: ['turn:turn.example.com']);
    late int asked;
    late Completer<List<IceServer>> answer;

    Future<List<IceServer>> ask() {
      asked++;
      return answer.future;
    }

    setUp(() async {
      asked = 0;
      answer = Completer();
      session = FakeTinodeSession(chats: [chat(bob, name: 'Bob')]);
      media = FakeCallMediaFactory();
      system = FakeSystemCalls();
      await setUpCalls(iceServers: ask);
    });

    test('a placed call asks once, and offers once they arrive', () async {
      await controller().start(bob, audioOnly: true);
      expect(asked, 1);
      session.emitInfo(callInfo(CallEvent.accept, 1));
      await settle();
      expect(session.calls, isNot(contains('call usrBob 1 offer')));

      answer.complete(const [relay]);
      await settle();
      expect(session.calls.last, 'call usrBob 1 offer');
      expect(await media.last.iceServers, [
        ...session.serverInfo.iceServers,
        relay,
      ]);
    });

    test('a ringing call asks only once accepted', () async {
      session.emitMessage(invite(4));
      await settle();
      expect(asked, 0);

      await controller().accept();
      expect(asked, 1);
    });

    test('a call declined never asks', () async {
      session.emitMessage(invite(4));
      await settle();
      controller().decline();
      await settle();
      expect(asked, 0);
    });

    test('hanging up while they load sends no offer', () async {
      await controller().start(bob, audioOnly: true);
      session.emitInfo(callInfo(CallEvent.accept, 1));
      await settle();
      controller().hangUp();
      answer.complete(const [relay]);
      await settle();

      expect(session.calls, isNot(contains('call usrBob 1 offer')));
      expect(call()!.stage, CallStage.ended);
      expect(call()!.failure, isNull);
    });

    test('a call accepted on the system screen asks once connected', () async {
      session
        ..histories[bob] = [invite(4)]
        ..emitStatus(const Reconnecting(attempt: 1, retryIn: Duration.zero));
      system.emit(
        const SystemCallAccepted(topic: bob, seq: 4, audioOnly: true),
      );
      await settle();
      expect(asked, 0);

      session.emitStatus(const Connected());
      await settle();
      expect(asked, 1);
      answer.complete(const [relay]);
      expect(await media.last.iceServers, contains(relay));
    });

    test('a host that fails does not end the call', () async {
      await controller().start(bob, audioOnly: true);
      answer.completeError(StateError('no network'));
      session.emitInfo(callInfo(CallEvent.accept, 1));
      await settle();

      expect(session.calls.last, 'call usrBob 1 offer');
      expect(await media.last.iceServers, session.serverInfo.iceServers);
    });
  });

  group("the phone's call screen", () {
    test('an incoming call rings there with the chat name', () async {
      container.listen(chatListControllerProvider, (_, _) {});
      await settle();

      session.emitMessage(invite(4));
      await settle();
      expect(system.log, ['ring usrBob 4 video Bob 30s']);

      await controller().accept();
      expect(system.log.last, 'acceptedInApp usrBob 4');

      media.last.emitLink(CallLinkState.connected);
      await settle();
      expect(system.log.last, 'connected usrBob 4');

      controller().hangUp();
      await settle();
      expect(system.log.last, 'end usrBob 4');
    });

    test('an outgoing call is placed there', () async {
      await controller().start(bob, audioOnly: true);
      await settle();
      expect(system.reported.single.direction, CallDirection.outgoing);
      expect(system.log, ['placed usrBob 1 null']);

      controller().hangUp();
      await settle();
      expect(system.log.last, 'end usrBob 1');
    });

    test('a call the caller gives up on is missed', () async {
      session.emitMessage(invite(4));
      await settle();

      session.emitInfo(callInfo(CallEvent.hangUp, 4));
      await settle();

      expect(system.log.last, 'end usrBob 4 missed');
    });

    test('a call declined in the app is not missed', () async {
      session.emitMessage(invite(4));
      await settle();

      controller().decline();
      await settle();

      expect(system.log.last, 'end usrBob 4');
    });

    test('accepting there takes the ringing call', () async {
      session.emitMessage(invite(4));
      await settle();

      system.emit(
        const SystemCallAccepted(topic: bob, seq: 4, audioOnly: false),
      );
      await settle();

      expect(session.calls.last, 'call usrBob 4 accept');
      expect(call()!.acceptedHere, isTrue);
      expect(system.log, isNot(contains('acceptedInApp usrBob 4')));
    });

    test('declining there hangs up', () async {
      session.emitMessage(invite(4));
      await settle();

      system.emit(const SystemCallEnded(topic: bob, seq: 4));
      await settle();

      expect(session.calls, contains('call usrBob 4 hangUp'));
      expect(call()!.stage, CallStage.ended);
    });

    test('muting there mutes the microphone, once', () async {
      session.emitMessage(invite(4));
      await settle();
      await controller().accept();

      system
        ..emit(const SystemCallMuted(topic: bob, seq: 4, muted: true))
        // The system reports the change it was told about back.
        ..emit(const SystemCallMuted(topic: bob, seq: 4, muted: true));

      expect(call()!.micOn, isFalse);
      expect(media.last.log.where((l) => l == 'mic off'), hasLength(1));
    });

    test('muting in the app shows there', () async {
      await controller().start(bob, audioOnly: true);
      await settle();

      controller().toggleMicrophone();
      await settle();

      expect(system.log.last, 'muted usrBob 1 true');
    });

    test(
      'declining there a call this session never saw tells the caller',
      () async {
        system.emit(const SystemCallEnded(topic: bob, seq: 9));
        await settle();

        expect(session.calls.last, 'call usrBob 9 hangUp');
        expect(call(), isNull);
      },
    );

    test('declining there while suspended wakes the session first', () async {
      session.emitStatus(const Suspended());

      system.emit(const SystemCallEnded(topic: bob, seq: 9));
      await settle();
      expect(session.calls.last, 'resume');

      session.emitStatus(const Connected());
      await settle();
      expect(session.calls.last, 'call usrBob 9 hangUp');
    });

    test('a call accepted there that this session never saw joins', () async {
      session.histories[bob] = [invite(4)];

      system.emit(
        const SystemCallAccepted(topic: bob, seq: 4, audioOnly: true),
      );
      expect(call()!.stage, CallStage.connecting);
      await settle();

      expect(
        session.calls,
        containsAllInOrder([
          'attach usrBob',
          'history usrBob since 4',
          'call usrBob 4 accept',
        ]),
      );
      expect(media.last.log, ['open audio', 'speaker off']);
      expect(call()!.acceptedHere, isTrue);
    });

    test('a call accepted there that is already over ends', () async {
      session.histories[bob] = [invite(4), update(5, 4, CallState.finished)];

      system.emit(
        const SystemCallAccepted(topic: bob, seq: 4, audioOnly: true),
      );
      await settle();

      expect(call()!.stage, CallStage.ended);
      expect(session.calls, isNot(contains('call usrBob 4 accept')));
      expect(session.attachCount(bob), 0);
    });

    test('a call accepted there waits for the connection', () async {
      session
        ..histories[bob] = [invite(4)]
        ..emitStatus(const Reconnecting(attempt: 1, retryIn: Duration.zero));

      system.emit(
        const SystemCallAccepted(topic: bob, seq: 4, audioOnly: true),
      );
      await settle();
      session.emitStatus(
        const Reconnecting(attempt: 2, retryIn: Duration.zero),
      );
      expect(call()!.stage, CallStage.connecting);
      expect(session.calls, isNot(contains('attach usrBob')));

      session.emitStatus(const Connected());
      await settle();
      expect(session.calls.last, 'call usrBob 4 accept');

      // Once joined, a drop ends it as before.
      session.emitStatus(
        const Reconnecting(attempt: 1, retryIn: Duration.zero),
      );
      expect(call()!.failure, CallFailure.connectionLost);
    });

    test('a call accepted there before the app started joins', () async {
      session = FakeTinodeSession(
        chats: [chat(bob, name: 'Bob')],
        histories: {
          bob: [invite(4)],
        },
      );
      system = FakeSystemCalls()
        ..acceptedCalls.add(
          const SystemCall(
            topic: bob,
            seq: 4,
            direction: CallDirection.incoming,
            audioOnly: false,
          ),
        );
      await setUpCalls();
      await settle();

      expect(session.calls.last, 'call usrBob 4 accept');
      expect(call()!.stage, CallStage.connecting);
    });

    test('a call accepted there while in another is declined', () async {
      await controller().start(bob, audioOnly: true);

      system.emit(
        const SystemCallAccepted(topic: carol, seq: 7, audioOnly: true),
      );

      expect(session.calls.last, 'call usrCarol 7 hangUp');
      await settle();
      expect(system.log.last, 'end usrCarol 7');
      expect(call()!.topic, bob);
    });
  });

  group('a call the phone rings by itself, for a call push', () {
    const ringing = SystemCallRinging(topic: bob, seq: 4, audioOnly: true);

    Future<void> settled() async {
      for (var i = 0; i < 4; i++) {
        await settle();
      }
    }

    test('is taken over, and the caller hears it rings', () async {
      session.histories[bob] = [invite(4, audioOnly: true)];
      system.emit(ringing);
      expect(call()!.stage, CallStage.incoming);
      expect(call()!.audioOnly, isTrue);
      await settled();

      expect(session.calls.last, 'call usrBob 4 ringing');
      // The phone rings already.
      expect(system.log, isEmpty);

      system.emit(
        const SystemCallAccepted(topic: bob, seq: 4, audioOnly: true),
      );
      await settled();
      expect(session.calls.last, 'call usrBob 4 accept');
    });

    // The link died while the app was paused, and nobody told it.
    group('over a dead link', () {
      late Completer<void> unanswered;

      setUp(() {
        session
          ..histories[bob] = [invite(4, audioOnly: true)]
          ..holdHistory = unanswered = Completer();
      });

      /// The check finds the link dead: it drops, and what was asked over it
      /// fails. Then it is back.
      Future<void> reconnect() async {
        session.emitStatus(
          const Reconnecting(attempt: 1, retryIn: Duration.zero),
        );
        unanswered.complete();
        await settled();
        session
          ..holdHistory = null
          ..emitStatus(const Connected());
        await settled();
      }

      test('goes on ringing', () async {
        system.emit(ringing);
        await settled();
        expect(session.calls, contains('resume probe 4s'));

        await reconnect();
        expect(call()!.stage, CallStage.incoming);
        expect(session.calls.last, 'call usrBob 4 ringing');
        expect(system.log, isEmpty);
      });

      test('and accepted there, joins once', () async {
        system.emit(
          const SystemCallAccepted(topic: bob, seq: 4, audioOnly: true),
        );
        await settled();
        expect(session.calls, contains('resume probe 4s'));

        await reconnect();
        expect(call()!.stage, CallStage.connecting);
        expect(
          session.calls.where((c) => c == 'call usrBob 4 accept'),
          hasLength(1),
        );
      });
    });

    test('opens a suspended session, and waits for it', () async {
      session
        ..histories[bob] = [invite(4, audioOnly: true)]
        ..emitStatus(const Suspended());
      system.emit(ringing);
      await settled();
      expect(session.calls.last, 'resume');

      session.emitStatus(const Connected());
      await settled();
      expect(session.calls.last, 'call usrBob 4 ringing');
    });

    test('stops, as missed, when it is over', () async {
      session.histories[bob] = [
        invite(4, audioOnly: true),
        update(5, 4, CallState.missed),
      ];
      system.emit(ringing);
      await settled();

      expect(call()!.stage, CallStage.ended);
      expect(system.log.last, 'end usrBob 4 missed');
      expect(session.attachCount(bob), 0);
    });

    test('stops when another device took it, and is not hung up', () async {
      session.histories[bob] = [
        invite(4, audioOnly: true),
        update(5, 4, CallState.accepted),
      ];
      system.emit(ringing);
      await settled();

      expect(call(), isNull);
      expect(system.log.last, 'end usrBob 4');
      expect(session.calls, isNot(contains('call usrBob 4 hangUp')));
    });

    test('is the one the app rings for already', () async {
      session.emitMessage(invite(4, audioOnly: true));
      await settle();
      final before = List.of(session.calls);

      system.emit(ringing);
      await settled();
      expect(call()!.stage, CallStage.incoming);
      expect(session.calls, before);
      expect(system.ringing, hasLength(1));
    });

    test('stops at once if it was declined here before its push', () async {
      session.emitMessage(invite(4, audioOnly: true));
      await settle();
      controller().decline();
      await settle();
      system.ringing.add('$bob 4');

      system.emit(ringing);
      await settled();
      expect(call()!.isOver, isTrue);
      expect(system.log.last, 'stopRinging usrBob 4');
    });

    test('while in another is declined', () async {
      await controller().start(carol, audioOnly: true);
      system.emit(ringing);
      await settled();

      expect(session.calls.last, 'call usrBob 4 hangUp');
      expect(system.log.last, 'end usrBob 4');
      expect(call()!.topic, carol);
    });

    test('of a kind the host turned off stops, undeclined', () async {
      session = FakeTinodeSession(chats: [chat(bob, name: 'Bob')]);
      system = FakeSystemCalls();
      await setUpCalls(features: const TinodeChatFeatures(voiceCalls: false));
      system.ringing.add('$bob 4');
      system.emit(ringing);
      await settled();

      expect(call(), isNull);
      expect(system.log.last, 'stopRinging usrBob 4');
      expect(session.calls, isNot(contains('call usrBob 4 hangUp')));
    });

    group('in an app that was closed', () {
      setUp(() async {
        session = FakeTinodeSession(
          chats: [chat(bob, name: 'Bob')],
          histories: {
            bob: [invite(4, audioOnly: true)],
          },
        );
        system = FakeSystemCalls();
        container =
            createTestContainer(
                connector: connectTo(session),
                credentials: TinodeCredentials.token(session.token),
                callMedia: media.call,
                systemCalls: system,
                callTones: tones,
                startsOnScreen: false,
              )
              ..listen(sessionControllerProvider, (_, _) {})
              ..listen(callControllerProvider, (_, _) {});
        await settled();
        expect(session.calls, isEmpty);
      });

      test('connects for it', () async {
        system.emit(ringing);
        await settled();
        expect(call()!.stage, CallStage.incoming);
        expect(session.calls.last, 'call usrBob 4 ringing');
      });

      test('and answered at once, joins once', () async {
        // The phone lists it as accepted too.
        system
          ..acceptedCalls.add(
            const SystemCall(
              topic: bob,
              seq: 4,
              direction: CallDirection.incoming,
              audioOnly: true,
            ),
          )
          ..emit(ringing)
          ..emit(const SystemCallAccepted(topic: bob, seq: 4, audioOnly: true));
        await settled();
        expect(call()!.stage, CallStage.connecting);
        expect(
          session.calls.where((c) => c == 'call usrBob 4 accept'),
          hasLength(1),
        );
      });

      test('and declined at once, tells the caller', () async {
        system
          ..emit(ringing)
          ..emit(const SystemCallEnded(topic: bob, seq: 4));
        await settled();
        expect(call()!.isOver, isTrue);
        expect(session.calls, contains('call usrBob 4 hangUp'));
        expect(session.calls, isNot(contains('call usrBob 4 accept')));
      });
    });
  });
}
