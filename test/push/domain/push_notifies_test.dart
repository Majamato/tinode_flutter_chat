import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/push/domain/push_notifies.dart';

import '../../support/fixtures.dart';

void main() {
  bool notifies(TinodePush push, {int read = 0, bool obeySilent = false}) =>
      pushNotifies(push, me: alice, read: read, obeySilent: obeySilent);

  test("a new message does, unless it was read or is the user's own", () {
    const push = MessagePush(topic: friends, from: bob, seq: 4);
    expect(notifies(push, read: 3), isTrue);
    expect(notifies(push, read: 4), isFalse);
    expect(
      notifies(const MessagePush(topic: friends, from: alice, seq: 4)),
      isFalse,
    );
  });

  test('an edit, a call and a read marker do not', () {
    for (final push in const [
      MessagePush(topic: bob, from: bob, seq: 4, replaces: ':3'),
      MessagePush(topic: bob, from: bob, seq: 4, callState: CallState.missed),
      ReadPush(topic: bob, from: alice, seq: 4),
    ]) {
      expect(notifies(push), isFalse, reason: '$push');
    }
  });

  test('a group the user was added to does, a chat someone opened not', () {
    expect(notifies(const SubscriptionPush(topic: friends, from: bob)), isTrue);
    expect(
      notifies(const SubscriptionPush(topic: friends, from: alice)),
      isFalse,
    );
    expect(notifies(const SubscriptionPush(topic: bob, from: bob)), isFalse);
  });

  test("the server's silent counts only when asked to", () {
    const push = MessagePush(topic: bob, from: bob, seq: 4, silent: true);
    expect(notifies(push), isTrue);
    expect(notifies(push, obeySilent: true), isFalse);
  });
}
