import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_list_state.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_summary.dart';
import 'package:tinode_flutter_chat/src/chats/domain/load_status.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

import '../../support/fixtures.dart';

void main() {
  const hikers = 'grpHikers';
  final list = const ChatListState.loading().loaded([
    ChatSummary.fromSubscription(
      chat(bob, name: 'Bob', lastSeq: 4, read: 2, lastMessageAt: at(10)),
    ),
    ChatSummary.fromSubscription(
      chat(
        friends,
        name: 'Friends',
        lastSeq: 9,
        read: 9,
        lastMessageAt: at(20),
      ),
    ),
    ChatSummary.fromSubscription(chat(hikers, name: 'Hikers')),
  ]);

  test('orders chats newest first, chats without messages last', () {
    expect(list.status, LoadStatus.ready);
    expect(list.order, [friends, bob, hikers]);
  });

  test('a direct chat shows once it has a message, or one waits to be '
      'sent', () {
    final opened = list.put(ChatSummary.fromSubscription(chat(carol)));
    expect(opened.contains(carol), isTrue);
    expect(opened.order, same(list.order));

    final waiting = opened.update(carol, (c) => c.withUnsent(unsent: true));
    expect(waiting.order, contains(carol));
    expect(
      waiting.update(carol, (c) => c.withUnsent(unsent: false)).order,
      list.order,
    );

    final written = opened.update(carol, (c) => c.withMessage(1, at(30)));
    expect(written.order, [carol, friends, bob, hikers]);
  });

  test('a summary reads the subscription', () {
    final bobChat = list.byTopic[bob]!;
    expect(bobChat.title, 'Bob');
    expect(bobChat.kind, TopicKind.direct);
    expect(bobChat.unread, 2);
    expect(bobChat.initials, 'B');
    expect(bobChat.canWrite, isTrue);
  });

  test('a follower without W cannot write', () {
    final summary = ChatSummary.fromSubscription(chat(channel, mode: 'JRP'));
    expect(summary.canWrite, isFalse);
    expect(summary.kind, TopicKind.channel);
  });

  test('online and muted come from the subscription', () {
    final plain = ChatSummary.fromSubscription(chat(bob));
    expect((plain.online, plain.muted), (false, false));

    // Muted: the user's want lacks presence, though the mode may have it.
    final muted = ChatSummary.fromSubscription(
      chat(bob, online: true, want: 'JRWS'),
    );
    expect((muted.online, muted.muted), (true, true));
    expect(muted.withOnline(online: false).online, isFalse);
    expect(identical(muted.withOnline(online: true), muted), isTrue);
  });

  test('a new message moves the chat up and counts as unread', () {
    final updated = list.update(bob, (c) => c.withMessage(5, at(30)));

    expect(updated.order, [bob, friends, hikers]);
    expect(updated.byTopic[bob]!.unread, 3);
  });

  test('a read marker keeps the order instance', () {
    final updated = list.update(bob, (c) => c.withRead(4));

    expect(updated.byTopic[bob]!.unread, 0);
    expect(updated.order, same(list.order));
  });

  test('nothing new returns the same state', () {
    expect(list.update(bob, (c) => c.withRead(1)), same(list));
    expect(list.update(bob, (c) => c.withMessage(3, at(40))), same(list));
    expect(list.update('usrNobody', (c) => c.withRead(9)), same(list));
  });

  test('a newer message in the top chat keeps the order instance', () {
    final updated = list.update(friends, (c) => c.withMessage(10, at(50)));

    expect(updated.order, same(list.order));
  });

  test('failed keeps the chats', () {
    final failed = list.failed(ChatFailure.timeout);
    expect(failed.status, LoadStatus.failed);
    expect(failed.order, same(list.order));
  });

  test('initials take the first two words', () {
    final summary = ChatSummary.fromSubscription(
      chat(friends, name: 'the book club'),
    );
    expect(summary.initials, 'TB');
  });

  test('without drops a chat and its place in the order', () {
    final updated = list.without(bob);
    expect(updated.contains(bob), isFalse);
    expect(updated.order, [friends, hikers]);
    expect(updated.without(bob), same(updated));
  });

  test('ownership and member management come from the access mode', () {
    final owned = ChatSummary.fromSubscription(chat(friends, mode: 'JRWPASDO'));
    expect((owned.isOwner, owned.canManageMembers), (true, true));
    final member = ChatSummary.fromSubscription(chat(friends));
    expect((member.isOwner, member.canManageMembers), (false, false));
  });
}
