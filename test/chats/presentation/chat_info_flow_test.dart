import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/attachments/presentation/image_viewer_screen.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_header.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_presence_line.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_screen.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_info/chat_info_screen.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_info/chat_photo.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/confirm_sheet.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/back_button.dart';
import '../../support/fake_attachment_picker.dart';
import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/pump_tinode_chat.dart';

const strings = TinodeChatStrings();

void main() {
  late FakeTinodeSession session;

  setUp(() {
    session = FakeTinodeSession(
      chats: [
        chat(bob, name: 'Bob', lastSeq: 1, lastMessageAt: at(1)),
        chat(
          friends,
          name: 'Friends',
          lastSeq: 1,
          lastMessageAt: at(2),
          mode: 'JRWPASDO',
        ),
      ],
      histories: {
        bob: [message(bob, 1)],
        friends: [message(friends, 1)],
      },
    );
    session.memberLists[friends] = [
      member(alice, name: 'Alice', mode: 'JRWPASDO'),
      member(bob, name: 'Bob'),
    ];
  });

  Future<void> openInfo(WidgetTester tester, String title) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    await tester.tap(
      find.descendant(of: find.byType(ChatHeader), matching: find.text(title)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChatInfoScreen), findsOneWidget);
  }

  Finder inInfo(Finder finder) =>
      find.descendant(of: find.byType(ChatInfoScreen), matching: finder);

  testWidgets('back is the chevron: the chat is named below it', (
    tester,
  ) async {
    await openInfo(tester, 'Friends');
    expect(backText(), findsNothing);

    await tester.tap(backButton());
    await tester.pumpAndSettle();
    expect(find.byType(ChatInfoScreen), findsNothing);
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  Future<void> openPhoto(WidgetTester tester) async {
    await tester.tap(inInfo(find.byType(ChatPhoto)));
    await tester.pumpAndSettle();
  }

  testWidgets("a tap on the peer's photo opens it full screen", (tester) async {
    session.chats[0] = chat(
      bob,
      name: 'Bob',
      lastSeq: 1,
      lastMessageAt: at(1),
      photo: ProfilePhoto(type: 'png', data: base64.encode(pngBytes)),
    );
    await openInfo(tester, 'Bob');

    await openPhoto(tester);
    expect(find.byType(ImageViewerScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ImageViewerScreen),
        matching: find.text('Bob'),
      ),
      findsOneWidget,
    );

    await tester.tap(backButton());
    await tester.pumpAndSettle();
    expect(find.byType(ImageViewerScreen), findsNothing);
    expect(find.byType(ChatInfoScreen), findsOneWidget);
  });

  testWidgets("a group's photo given by ref opens full screen once "
      'downloaded', (tester) async {
    const photoRef = '/v0/file/s/friends.png';
    session.files[photoRef] = pngBytes;
    session.chats[1] = chat(
      friends,
      name: 'Friends',
      lastSeq: 1,
      lastMessageAt: at(2),
      mode: 'JRWPASDO',
      photo: const ProfilePhoto(type: 'png', ref: photoRef),
    );
    await openInfo(tester, 'Friends');

    await openPhoto(tester);
    expect(find.byType(ImageViewerScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ImageViewerScreen),
        matching: find.text('Friends'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('initials open nothing', (tester) async {
    await openInfo(tester, 'Bob');

    await openPhoto(tester);
    expect(find.byType(ImageViewerScreen), findsNothing);
    expect(find.byType(ChatInfoScreen), findsOneWidget);
  });

  testWidgets("a direct chat's info says when the peer was last seen", (
    tester,
  ) async {
    session.chats[0] = chat(
      bob,
      name: 'Bob',
      lastSeq: 1,
      lastMessageAt: at(1),
      seen: DateTime.now().subtract(const Duration(days: 3)),
    );
    await openInfo(tester, 'Bob');

    final lastSeen = inInfo(find.textContaining(strings.lastSeenOn('')));
    expect(lastSeen, findsOneWidget);

    // Online outranks it, as in the header.
    session.emitPresence(
      const PresMessage(topic: 'me', event: PresenceEvent.online, source: bob),
    );
    await tester.pump();
    expect(inInfo(find.text(strings.online)), findsOneWidget);
    expect(lastSeen, findsNothing);
  });

  testWidgets("a group's info has no presence", (tester) async {
    await openInfo(tester, 'Friends');

    expect(inInfo(find.byType(ChatPresenceLine)), findsOneWidget);
    expect(inInfo(find.text(strings.online)), findsNothing);
    expect(inInfo(find.textContaining(strings.lastSeenOn(''))), findsNothing);
  });

  Future<void> confirm(WidgetTester tester, String action) async {
    await tester.tap(
      find.descendant(
        of: find.byType(ConfirmSheet),
        matching: find.text(action),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('deletes a 1:1 chat and goes back to the list', (tester) async {
    await openInfo(tester, 'Bob');

    await tester.tap(find.text(strings.deleteChat));
    await tester.pumpAndSettle();
    expect(find.text(strings.deleteChatConfirm), findsOneWidget);
    await confirm(tester, strings.deleteChat);

    expect(session.deletedChats, [bob]);
    expect(find.text(strings.chatListTitle), findsOneWidget);
    expect(find.text('Bob'), findsNothing);
  });

  testWidgets('the owner sees members, removes one, deletes the group', (
    tester,
  ) async {
    await openInfo(tester, 'Friends');
    expect(find.text(strings.members), findsOneWidget);
    expect(find.text(strings.ownerLabel), findsOneWidget);

    await tester.tap(find.byTooltip(strings.removeMember));
    await tester.pumpAndSettle();
    expect(find.text(strings.removeMemberConfirmTitle('Bob')), findsOneWidget);
    await confirm(tester, strings.removeMember);
    expect(session.removedMembers[friends], [bob]);
    expect(find.byTooltip(strings.removeMember), findsNothing);

    await tester.tap(find.text(strings.deleteGroup));
    await tester.pumpAndSettle();
    await confirm(tester, strings.deleteGroup);
    expect(session.deletedChats, [friends]);
    expect(find.text(strings.chatListTitle), findsOneWidget);
  });

  testWidgets('a refusal shows and keeps the chat', (tester) async {
    session.failDeleteChat = const ServerException(403, 'forbidden');
    await openInfo(tester, 'Bob');

    await tester.tap(find.text(strings.deleteChat));
    await tester.pumpAndSettle();
    await confirm(tester, strings.deleteChat);

    expect(find.byType(ChatInfoScreen), findsOneWidget);
    expect(find.text(strings.rejected), findsOneWidget);
  });

  Future<void> openThenLose(
    WidgetTester tester,
    String title,
    String topic, {
    bool elsewhere = false,
  }) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();

    if (elsewhere) {
      session.chats.removeWhere((c) => c.topic == topic);
    }
    session.emitPresence(
      PresMessage(topic: 'me', event: PresenceEvent.gone, source: topic),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a group the user is no longer in says so, keeps its messages '
      'and can be deleted', (tester) async {
    await openThenLose(tester, 'Friends', friends);

    expect(find.text('message 1'), findsOneWidget);
    expect(find.text(strings.formerGroup), findsOneWidget);
    expect(find.text(strings.messageHint), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(ChatHeader),
        matching: find.text('Friends'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip(strings.removeMember), findsNothing);
    expect(find.text(strings.deleteGroup), findsNothing);

    await tester.tap(find.text(strings.deleteChat));
    await tester.pumpAndSettle();
    expect(find.text(strings.deleteFormerGroupConfirm), findsOneWidget);
    await confirm(tester, strings.deleteChat);
    expect(session.deletedChats, isEmpty);
    expect(find.text(strings.chatListTitle), findsOneWidget);
    expect(find.text('Friends'), findsNothing);
  });

  testWidgets('its row in the chat list says so too', (tester) async {
    await openThenLose(tester, 'Friends', friends);
    await tester.tap(backButton());
    await tester.pumpAndSettle();

    expect(find.text('Friends'), findsOneWidget);
    expect(find.text(strings.formerGroup), findsOneWidget);
  });

  testWidgets('an open direct chat deleted on another device says so, '
      'without a composer', (tester) async {
    await openThenLose(tester, 'Bob', bob, elsewhere: true);

    expect(find.text(strings.chatGone), findsOneWidget);
    expect(find.text(strings.retry), findsNothing);
    expect(find.text(strings.messageHint), findsNothing);
  });

  testWidgets('an open direct chat whose other user deleted their account '
      'says so, keeps its messages and can be deleted', (tester) async {
    await openThenLose(tester, 'Bob', bob);

    expect(find.text('message 1'), findsOneWidget);
    expect(find.text(strings.accountDeleted), findsOneWidget);
    expect(find.text(strings.messageHint), findsNothing);
    expect(find.byTooltip(strings.voiceCall), findsNothing);
    expect(find.byTooltip(strings.videoCall), findsNothing);

    await tester.tap(
      find.descendant(of: find.byType(ChatHeader), matching: find.text('Bob')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.deleteChat));
    await tester.pumpAndSettle();
    expect(find.text(strings.deleteFormerGroupConfirm), findsOneWidget);
    await confirm(tester, strings.deleteChat);
    expect(session.deletedChats, [bob]);
    expect(find.text(strings.chatListTitle), findsOneWidget);
    expect(find.text('Bob'), findsNothing);
  });

  testWidgets('after signing in again, a chat with a deleted account has no '
      'name, nothing unread and no messages', (tester) async {
    session
      ..erased.add(bob)
      ..chats.removeWhere((c) => c.topic == bob)
      ..chats.add(chat(bob, lastSeq: 4, lastMessageAt: at(1), nameless: true));
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );
    await tester.pumpAndSettle();

    expect(find.text(strings.deletedAccount), findsOneWidget);
    expect(find.text(strings.accountDeleted), findsOneWidget);
    expect(find.text(bob), findsNothing);
    expect(find.text('4'), findsNothing);

    await tester.tap(find.text(strings.deletedAccount));
    await tester.pumpAndSettle();
    expect(find.text(strings.chatMessagesGone), findsOneWidget);
    expect(find.text(strings.accountDeleted), findsOneWidget);
    expect(find.text(strings.messageHint), findsNothing);
  });

  testWidgets('a group names who left, and says whose account was deleted', (
    tester,
  ) async {
    session.memberLists[friends] = [
      member(alice, name: 'Alice', mode: 'JRWPASDO'),
    ];
    session
      ..histories[friends] = [
        message(friends, 1),
        message(friends, 2, from: carol),
      ]
      ..chats.removeWhere((c) => c.topic == friends)
      ..chats.add(
        chat(friends, name: 'Friends', lastSeq: 2, lastMessageAt: at(2)),
      )
      ..erased.add(bob)
      ..descriptions[carol] = const TopicDescription(
        public: Profile(name: 'Carol'),
      );
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();

    expect(find.text(strings.deletedAccount), findsOneWidget);
    expect(find.text('Carol'), findsOneWidget);
    expect(find.text(strings.unknownMember), findsNothing);
    expect(session.calls.where((c) => c == 'description $bob'), hasLength(1));
  });
}
