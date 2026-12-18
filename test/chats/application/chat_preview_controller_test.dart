import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_preview_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_preview.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

void main() {
  late FakeTinodeSession session;
  late ProviderContainer container;

  setUp(() async {
    session = FakeTinodeSession(
      chats: [
        chat(bob, name: 'Bob', lastSeq: 3, read: 3, lastMessageAt: at(3)),
      ],
    );
    container = (await loggedInContainer(session))
      ..listen(chatListControllerProvider, (_, _) {})
      ..listen(chatPreviewControllerProvider, (_, _) {});
    await settle();
  });

  Future<void> later() async {
    // The cache writes, then the preview reads it back.
    for (var i = 0; i < 5; i++) {
      await settle();
    }
  }

  ChatPreview? bobPreview() => container.read(chatPreviewProvider(bob));

  test('with nothing cached, a sync brings the previews of unread direct '
      'chats only', () async {
    final server = FakeTinodeSession(
      chats: [
        chat(bob, name: 'Bob', lastSeq: 1, lastMessageAt: at(1)),
        chat(carol, name: 'Carol', lastSeq: 1, read: 1, lastMessageAt: at(1)),
        chat(friends, name: 'Friends', lastSeq: 1, lastMessageAt: at(1)),
      ],
      histories: {
        bob: [message(bob, 1, text: 'hi there')],
        carol: [message(carol, 1, from: carol)],
        friends: [message(friends, 1, from: carol)],
      },
    );
    final fresh = (await loggedInContainer(server))
      ..listen(chatListControllerProvider, (_, _) {})
      ..listen(chatPreviewControllerProvider, (_, _) {});
    ChatPreview? preview(String topic) =>
        fresh.read(chatPreviewProvider(topic));
    for (var i = 0; i < 400 && preview(bob) == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(preview(bob)?.text, 'hi there');
    expect(preview(carol), isNull);
    expect(preview(friends), isNull);
    expect(server.calls, isNot(contains('history $friends')));
  });

  test('with nothing cached, a chat on screen gets its preview, read or a '
      'group, also one the next sync brings', () async {
    final server = FakeTinodeSession(
      chats: [
        chat(carol, name: 'Carol', lastSeq: 1, read: 1, lastMessageAt: at(1)),
        chat(bob, name: 'Bob', lastSeq: 1, read: 1, lastMessageAt: at(1)),
      ],
      histories: {
        carol: [message(carol, 1, from: carol, text: 'hello')],
        bob: [message(bob, 1)],
        friends: [message(friends, 1, from: carol, text: 'hello all')],
      },
    );
    server.memberLists[friends] = [member(carol, name: 'Carol')];
    final fresh = (await loggedInContainer(server))
      ..listen(chatListControllerProvider, (_, _) {})
      ..listen(chatPreviewProvider(carol), (_, _) {})
      ..listen(chatPreviewProvider(friends), (_, _) {});
    ChatPreview? preview(String topic) =>
        fresh.read(chatPreviewProvider(topic));
    Future<void> until(bool Function() done) async {
      for (var i = 0; i < 400 && !done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    await until(() => preview(carol) != null);
    expect(preview(carol)?.text, 'hello');

    // The user was added to a group while offline.
    server
      ..chats.add(
        chat(friends, name: 'Friends', lastSeq: 1, lastMessageAt: at(2)),
      )
      ..emitStatus(const Connected());
    await until(() => preview(friends)?.senderName != null);
    expect(preview(friends)?.text, 'hello all');
    expect(preview(friends)?.senderName, 'Carol');
    expect(server.calls, isNot(contains('history $bob')));
  });

  test('a chat scrolled away before its turn is not fetched', () async {
    final waiting = container.listen(chatPreviewProvider(carol), (_, _) {});
    session
      ..chats.add(
        chat(carol, name: 'Carol', lastSeq: 1, read: 1, lastMessageAt: at(4)),
      )
      ..emitStatus(
        const Reconnecting(attempt: 1, retryIn: Duration(minutes: 1)),
      );
    await later();
    waiting.close();
    await later();
    session.emitStatus(const Connected());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(session.calls, isNot(contains('attach $carol')));
  });

  test('with nothing cached, a pres msg brings the preview', () async {
    final server = FakeTinodeSession(
      chats: [
        chat(bob, name: 'Bob', lastSeq: 1, lastMessageAt: at(1)),
        chat(friends, name: 'Friends', lastSeq: 2, lastMessageAt: at(2)),
      ],
      histories: {
        bob: [message(bob, 1, text: 'hi there')],
        friends: [message(friends, 2, from: carol, text: 'hello all')],
      },
    );
    server.memberLists[friends] = [member(carol, name: 'Carol')];
    final fresh = (await loggedInContainer(server))
      ..listen(chatListControllerProvider, (_, _) {})
      ..listen(chatPreviewControllerProvider, (_, _) {});
    ChatPreview? preview(String topic) =>
        fresh.read(chatPreviewProvider(topic));
    await later();
    server
      ..emitPresence(
        const PresMessage(
          topic: 'me',
          event: PresenceEvent.message,
          source: bob,
          seq: 1,
        ),
      )
      ..emitPresence(
        const PresMessage(
          topic: 'me',
          event: PresenceEvent.message,
          source: friends,
          seq: 2,
        ),
      );

    for (var i = 0; i < 400 && preview(friends)?.senderName == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }

    expect(preview(bob)?.text, 'hi there');
    expect(preview(friends)?.text, 'hello all');
    expect(preview(friends)?.senderName, 'Carol');
  });

  test('nothing cached: no preview', () {
    expect(bobPreview(), isNull);
  });

  test('a message that arrives is the preview, and stays cached', () async {
    session.emitMessage(message(bob, 4, text: 'hello'));
    await later();

    expect(bobPreview()?.text, 'hello');
    expect(bobPreview()?.kind, ChatPreviewKind.text);

    container
      ..invalidate(chatPreviewControllerProvider)
      ..listen(chatPreviewControllerProvider, (_, _) {});
    await later();
    expect(bobPreview()?.text, 'hello');
  });

  test(
    'after pres msg the preview stays until the new message is cached',
    () async {
      session.emitMessage(message(bob, 4, text: 'hello'));
      await later();

      session.emitPresence(
        const PresMessage(
          topic: 'me',
          event: PresenceEvent.message,
          source: bob,
          seq: 5,
        ),
      );
      await later();
      expect(bobPreview()?.text, 'hello');

      session.emitMessage(message(bob, 5, text: 'again'));
      await later();
      expect(bobPreview()?.text, 'again');
    },
  );
}
