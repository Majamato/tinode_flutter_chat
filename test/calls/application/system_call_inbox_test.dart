import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_push_handler.dart';
import 'package:tinode_flutter_chat/src/calls/application/system_call_inbox.dart';
import 'package:tinode_flutter_chat/src/calls/domain/system_calls.dart';

import '../../support/fixtures.dart';
import '../../support/test_container.dart';

void main() {
  const ringing = SystemCallRinging(topic: bob, seq: 1, audioOnly: true);
  const ended = SystemCallEnded(topic: bob, seq: 1);
  const later = SystemCallEnded(topic: bob, seq: 2);

  late StreamController<SystemCallAction> actions;
  late SystemCallInbox inbox;
  late List<SystemCallAction> taken;
  var woken = 0;

  setUp(() {
    actions = StreamController.broadcast(sync: true);
    woken = 0;
    inbox = SystemCallInbox(actions.stream, () => woken++);
    addTearDown(inbox.close);
    taken = [];
  });

  test('keeps what comes before a session, in order, and wakes it', () async {
    actions
      ..add(ringing)
      ..add(ended);
    expect(woken, 2);

    inbox.take(taken.add);
    actions.add(later);
    expect(taken, isEmpty);
    await settle();
    expect(taken, [ringing, ended, later]);
  });

  test('hands over at once afterwards, without waking', () async {
    inbox.take(taken.add);
    await settle();
    actions.add(ringing);
    expect(taken, [ringing]);
    expect(woken, 0);
  });

  test('keeps them again once given back', () async {
    final leave = inbox.take(taken.add);
    await settle();
    leave();
    actions.add(ringing);
    expect(taken, isEmpty);

    final others = <SystemCallAction>[];
    inbox.take(others.add);
    leave(); // Too late to matter.
    await settle();
    expect(others, [ringing]);
  });

  test('drops a call that is long over', () async {
    var now = DateTime.utc(2026, 12, 26);
    await withClock(Clock(() => now), () async {
      final inbox = SystemCallInbox(actions.stream, () {});
      addTearDown(inbox.close);
      actions.add(ringing);
      now = now.add(callPushLifetime);
      actions.add(later);

      inbox.take(taken.add);
      await settle();
    });
    expect(taken, [later]);
  });
}
