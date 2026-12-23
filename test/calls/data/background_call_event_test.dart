import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/src/calls/data/background_call_event.dart';
import 'package:tinode_flutter_chat/src/calls/domain/system_calls.dart';
import 'package:tinode_flutter_chat/src/session/data/tinode_session.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

void main() {
  late FakeTinodeSession session;

  Future<void> signal(SessionConnector connect) => signalRingingFromBackground(
    connect,
    HangUpCredentials(
      server: testConfig.server,
      apiKey: testConfig.apiKey,
      userAgent: testConfig.userAgent,
      token: session.token,
    ),
    bob,
    4,
  );

  setUp(() => session = FakeTinodeSession());

  test('logs in, says that the call rings, and closes', () async {
    await signal((_) async => session);

    expect(session.calls, contains('call usrBob 4 ringing'));
    expect(session.isClosed, isTrue);
  });

  test('a server that cannot be reached is no failure', () async {
    await signal((_) async => throw TimeoutException('no link'));
  });

  test('a connection that opens too late is closed, unused', () {
    fakeAsync((async) {
      final late = Completer<TinodeSession>();
      var isDone = false;
      unawaited(signal((_) => late.future).then((_) => isDone = true));

      async.elapse(backgroundRingingTimeout);
      expect(isDone, isTrue);

      late.complete(session);
      async.flushMicrotasks();
      expect(session.calls, isNot(contains('call usrBob 4 ringing')));
      expect(session.isClosed, isTrue);
    });
  });
}
