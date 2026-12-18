import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/session/application/background_policy.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/test_container.dart';

void main() {
  late FakeTinodeSession session;
  late ProviderContainer container;

  BackgroundPolicy policy() =>
      container.read(backgroundPolicyProvider.notifier);

  void run(void Function(FakeAsync async) body) => fakeAsync((async) {
    session = FakeTinodeSession();
    unawaited(loggedInContainer(session).then((c) => container = c));
    async.flushMicrotasks();
    body(async);
  });

  test('hidden, the session is suspended after the grace', () {
    run((async) {
      policy().hidden();
      async.elapse(backgroundGrace);
      expect(session.calls, contains('suspend'));
    });
  });

  test('a call keeps the session open in the background', () {
    run((async) {
      policy()
        ..keepOpen(inCall: true)
        ..hidden();
      async.elapse(backgroundGrace * 4);
      expect(session.calls, isNot(contains('suspend')));

      policy().keepOpen(inCall: false);
      async.elapse(backgroundGrace);
      expect(session.calls, contains('suspend'));
    });
  });

  test('a call starting in the background stops the countdown', () {
    run((async) {
      policy().hidden();
      async.elapse(backgroundGrace ~/ 2);
      policy().keepOpen(inCall: true);
      async.elapse(backgroundGrace);
      expect(session.calls, isNot(contains('suspend')));
    });
  });

  test('a call ending in the foreground starts no countdown', () {
    run((async) {
      policy()
        ..keepOpen(inCall: true)
        ..keepOpen(inCall: false);
      async.elapse(backgroundGrace * 2);
      expect(session.calls, isNot(contains('suspend')));
    });
  });

  test('a call beginning while suspended resumes the session', () {
    run((async) {
      policy().hidden();
      async.elapse(backgroundGrace);
      session.emitStatus(const Suspended());
      policy().keepOpen(inCall: true);
      expect(session.calls.last, 'resume');
    });
  });

  test('a call leaves an open session alone', () {
    run((async) {
      policy()
        ..hidden()
        ..keepOpen(inCall: true);
      expect(session.calls, isNot(contains('resume')));
    });
  });

  test('waking resumes for a moment, then suspends again', () {
    run((async) {
      policy().hidden();
      async.elapse(backgroundGrace);
      session
        ..emitStatus(const Suspended())
        ..calls.clear();
      policy().wake();
      expect(session.calls, ['resume']);
      async.elapse(backgroundGrace);
      expect(session.calls, ['resume', 'suspend']);
    });
  });

  group('work in the background', () {
    late Completer<void> work;

    void start() {
      work = Completer();
      unawaited(
        policy().holdOpen(() => work.future).then((_) {}, onError: (_) {}),
      );
    }

    test('leaves a suspended session alone', () {
      run((async) {
        policy().hidden();
        async.elapse(backgroundGrace);
        session
          ..emitStatus(const Suspended())
          ..calls.clear();
        start();
        work.complete();
        async.elapse(backgroundGrace * 2);
        expect(session.calls, isEmpty);
      });
    });

    test('failing, the grace still ends', () {
      run((async) {
        policy().hidden();
        session.calls.clear();
        start();
        async.elapse(backgroundGrace * 2);
        work.completeError(StateError('no'));
        async.flushMicrotasks();
        expect(session.calls, ['suspend']);
      });
    });

    test('in the grace it does not extend it', () {
      run((async) {
        policy().hidden();
        async.elapse(backgroundGrace ~/ 2);
        session.calls.clear();
        start();
        work.complete();
        async.elapse(backgroundGrace ~/ 4);
        expect(session.calls, isEmpty);
        async.elapse(backgroundGrace ~/ 4);
        expect(session.calls, ['suspend']);
      });
    });

    test('the grace ending waits for it', () {
      run((async) {
        policy().hidden();
        session.calls.clear();
        start();
        async.elapse(backgroundGrace * 2);
        expect(session.calls, isEmpty);
        work.complete();
        async.flushMicrotasks();
        expect(session.calls, ['suspend']);
      });
    });

    test('the app shown or a call meanwhile keeps the session', () {
      for (final takeOver in [
        () => policy().shown(),
        () => policy().keepOpen(inCall: true),
      ]) {
        run((async) {
          policy().hidden();
          start();
          async.elapse(backgroundGrace);
          takeOver();
          work.complete();
          async.elapse(backgroundGrace * 2);
          expect(session.calls, isNot(contains('suspend')));
        });
      }
    });

    test('on screen it changes nothing', () {
      run((async) {
        session.calls.clear();
        start();
        work.complete();
        async.elapse(backgroundGrace * 2);
        expect(session.calls, isEmpty);
      });
    });
  });
}
