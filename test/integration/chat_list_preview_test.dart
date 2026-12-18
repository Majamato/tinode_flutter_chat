@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_preview_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/send_controller.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';

import 'account_test.dart' show signUp;
import 'group_chat_test.dart' show eventually;
import 'push_fetch_test.dart' show wake;
import 'read_marker_test.dart' show loginAfresh, readChat, sendFrom;

// Runs against ../tinode-tests:
//   flutter test --tags integration --run-skipped --concurrency=1
// Each test signs up its own users and deletes them at the end.

/// The seq of the message [topic]'s row shows, as long as it is on screen.
int? Function() rowOf(ProviderContainer user, String topic) {
  user.listen(chatPreviewProvider(topic), (_, _) {});
  return () => user.read(chatPreviewProvider(topic))?.seq;
}

Future<void> open(ProviderContainer user, String topic) async {
  user
    ..listen(chatControllerProvider(topic), (_, _) {})
    ..listen(sendControllerProvider(topic), (_, _) {});
}

void main() {
  test('a chat someone only opened shows once it has a message', () async {
    final (alice, _, aliceId) = await signUp('Alice');
    final (bob, _, bobId) = await signUp('Bob');
    await open(bob, aliceId);
    await eventually(
      "the chat among alice's",
      () => alice.read(chatListControllerProvider).byTopic.containsKey(bobId),
    );
    expect(alice.read(chatListControllerProvider).order, isEmpty);

    await sendFrom(bob, aliceId, 'hello');
    await eventually(
      'the chat in the list',
      () => alice.read(chatListControllerProvider).order.contains(bobId),
    );
  });

  test('a fresh login shows the last message of a chat read before', () async {
    final (alice, login, aliceId) = await signUp('Alice');
    final (bob, _, bobId) = await signUp('Bob');
    await open(bob, aliceId);
    final seq = await sendFrom(bob, aliceId, 'hello');
    await eventually(
      'it arrived',
      () => alice.read(chatSummaryProvider(bobId))?.unread == 1,
    );
    await readChat(alice, bobId);

    final fresh = await loginAfresh(login);
    final row = rowOf(fresh, bobId);
    await eventually('the last message', () => row() == seq);
  });

  test('a group joined while away shows its message', () async {
    final (owner, _, _) = await signUp('Owner');
    final (member, _, memberId) = await signUp('Member');
    final device = member.read(activeSessionProvider)!..suspend();
    final session = owner.read(activeSessionProvider)!;
    final group = await session.createGroup(
      public: const Profile(name: 'While away'),
    );
    await session.addMember(group, memberId);
    await session.publish(group, const PlainText('welcome'));

    await wake(device);
    await eventually(
      'the group',
      () => member.read(chatListControllerProvider).order.contains(group),
    );
    final row = rowOf(member, group);
    await eventually('its message', () => row() == 1);
  });

  test('deleting the newest message for everyone brings the one before it '
      'back to the list', () async {
    final (alice, _, aliceId) = await signUp('Alice');
    final (bob, _, _) = await signUp('Bob');
    // Only there: a 1:1 chat on this server doesn't let one.
    final session = bob.read(activeSessionProvider)!;
    final group = await session.createGroup(
      public: const Profile(name: 'Deletions'),
    );
    await session.addMember(group, aliceId);
    await open(bob, group);
    final row = rowOf(alice, group);
    final first = await sendFrom(bob, group, 'one');
    final second = await sendFrom(bob, group, 'two');
    await eventually('the newest message', () => row() == second);

    await bob.read(chatControllerProvider(group).notifier).delete({
      second,
    }, forEveryone: true);
    await eventually('the one before it', () => row() == first);
    await eventually(
      'one unread',
      () => alice.read(chatSummaryProvider(group))?.unread == 1,
    );
  });

  test('removed while away with the group open: told, and not back in '
      'it', () async {
    final (owner, _, _) = await signUp('Owner');
    final (member, _, memberId) = await signUp('Member');
    final session = owner.read(activeSessionProvider)!;
    final group = await session.createGroup(
      public: const Profile(name: 'Removal'),
    );
    await session.addMember(group, memberId);
    await session.publish(group, const PlainText('hello'));
    await eventually(
      'the group',
      () => member.read(chatListControllerProvider).order.contains(group),
    );
    await open(member, group);
    await eventually(
      'its message',
      () => member.read(chatControllerProvider(group)).seqs.isNotEmpty,
    );

    final device = member.read(activeSessionProvider)!..suspend();
    await session.removeMember(group, memberId);
    await session.publish(group, const PlainText('without them'));
    await wake(device);
    await eventually(
      'the member is told',
      () => member.read(chatSummaryProvider(group))?.isFormer ?? false,
    );
    await Future<void>.delayed(const Duration(seconds: 1));

    expect(member.read(chatControllerProvider(group)).seqs, [1]);
    final members = await session.members(group);
    expect(members.map((m) => m.userId), isNot(contains(memberId)));
  });
}
