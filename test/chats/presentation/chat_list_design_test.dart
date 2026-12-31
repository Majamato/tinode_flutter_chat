import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_list_header.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_list_screen.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_list_tile.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_online_dot.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_preview_line.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_unread_badge.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_search/chat_search_screen.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/pump_tinode_chat.dart';

const icons = TinodeChatIcons();

void main() {
  const strings = TinodeChatStrings();
  late FakeTinodeSession session;

  setUp(() {
    session = FakeTinodeSession(
      chats: [
        chat(
          bob,
          name: 'Bob',
          lastSeq: 2,
          read: 2,
          lastMessageAt: at(2),
          online: true,
        ),
        chat(
          friends,
          name: 'Friends',
          lastSeq: 5,
          read: 1,
          lastMessageAt: at(1),
          want: 'JRWS',
        ),
      ],
    );
  });

  Future<void> pumpList(WidgetTester tester) => pumpTinodeChat(
    tester,
    session,
    credentials: TinodeCredentials.token(session.token),
    theme: TinodeChatTheme.materialTheme(),
  );

  Finder dotOf(String topic) => find.descendant(
    of: find.byWidgetPredicate((w) => w is ChatOnlineDot && w.topic == topic),
    matching: find.byType(Container),
  );

  testWidgets('a direct chat online has the dot, until pres off', (
    tester,
  ) async {
    await pumpList(tester);
    expect(dotOf(bob), findsOneWidget);
    expect(dotOf(friends), findsNothing);

    session.emitPresence(
      const PresMessage(topic: 'me', event: PresenceEvent.offline, source: bob),
    );
    await tester.pump();
    expect(dotOf(bob), findsNothing);
  });

  testWidgets('no dot while the host turns presence off', (tester) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      features: const TinodeChatFeatures(presence: false),
    );
    expect(find.text('Bob'), findsOneWidget);
    expect(dotOf(bob), findsNothing);

    session.emitPresence(
      const PresMessage(topic: 'me', event: PresenceEvent.online, source: bob),
    );
    await tester.pump();
    expect(dotOf(bob), findsNothing);
  });

  testWidgets('no dot for a peer who hides their presence', (tester) async {
    session.chats[0] = Subscription(
      topic: bob,
      lastSeq: 2,
      read: 2,
      lastMessageAt: at(2),
      online: true,
      public: const Profile(name: 'Bob', raw: {'x-presence': 'hidden'}),
      access: chat(bob).access,
    );
    await pumpList(tester);
    expect(find.text('Bob'), findsOneWidget);
    expect(dotOf(bob), findsNothing);
  });

  testWidgets('a muted chat has the icon and a grey badge', (tester) async {
    await pumpList(tester);

    expect(find.byIcon(icons.muted), findsOneWidget);
    final badge = tester.widget<Container>(
      find.descendant(
        of: find.byType(ChatUnreadBadge),
        matching: find.byType(Container),
      ),
    );
    final context = tester.element(find.byType(ChatUnreadBadge).first);
    expect(
      (badge.decoration! as ShapeDecoration).color,
      TinodeChatTheme.of(context).mutedBadgeColor,
    );
    // Unread but not cached here: the line waits for the message.
    expect(
      find.descendant(
        of: find.byType(ChatPreviewLine).last,
        matching: find.text(''),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the newest message is the preview: text, then a missed call', (
    tester,
  ) async {
    await pumpList(tester);

    session.emitMessage(message(bob, 3, text: 'see you'));
    await tester.pumpAndSettle();
    expect(find.text('see you'), findsOneWidget);

    session.emitMessage(
      DataMessage(
        topic: bob,
        seq: 4,
        from: bob,
        time: at(4),
        head: const MessageHead(callState: CallState.missed, audioOnly: true),
        content: DraftyContent(Drafty.videoCall(audioOnly: true)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('see you'), findsNothing);
    expect(find.text(strings.missedVoiceCall), findsOneWidget);
  });

  testWidgets('a declined call reads as declined, but not to its caller', (
    tester,
  ) async {
    await pumpList(tester);
    DataMessage declined(int seq, {required String from}) => DataMessage(
      topic: bob,
      seq: seq,
      from: from,
      time: at(seq),
      head: const MessageHead(callState: CallState.declined, audioOnly: true),
      content: DraftyContent(Drafty.videoCall(audioOnly: true)),
    );

    session.emitMessage(declined(3, from: bob));
    await tester.pumpAndSettle();
    expect(
      find.text('${strings.voiceCall} · ${strings.callDeclined}'),
      findsOneWidget,
    );
    expect(find.text(strings.missedVoiceCall), findsNothing);

    session.emitMessage(declined(4, from: alice));
    await tester.pumpAndSettle();
    expect(find.text(strings.voiceCall), findsOneWidget);
    expect(find.textContaining(strings.callDeclined), findsNothing);
  });

  testWidgets("the user's own newest message reads You, in any chat", (
    tester,
  ) async {
    await pumpList(tester);

    session
      ..emitMessage(message(bob, 3, from: alice, text: 'on my way'))
      ..emitMessage(message(friends, 6, from: alice, text: 'hi all'));
    await tester.pumpAndSettle();

    expect(find.text('on my way'), findsOneWidget);
    expect(find.text('hi all'), findsOneWidget);
    expect(find.text('${strings.youLabel}:'), findsNWidgets(2));
  });

  testWidgets('the search field opens the chat search', (tester) async {
    await pumpList(tester);

    await tester.tap(find.text(strings.searchChats));
    await tester.pumpAndSettle();
    expect(find.byType(ChatSearchScreen), findsOneWidget);
  });

  testWidgets('the chats scroll under the app bar, starting below it', (
    tester,
  ) async {
    await pumpList(tester);

    expect(
      tester.getTopLeft(find.byType(ChatListTile).first).dy,
      tester.getBottomLeft(find.byType(ChatListHeader)).dy,
    );
    expect(
      tester
          .getTopLeft(
            find.descendant(
              of: find.byType(ChatListScreen),
              matching: find.byType(ListView),
            ),
          )
          .dy,
      0,
    );
  });

  testWidgets('a link down for a second turns "Chats" into reconnecting, '
      'with the bar and the list where they were', (tester) async {
    await pumpList(tester);
    final header = tester.getRect(find.byType(ChatListHeader));
    final screen = tester.getRect(find.byType(ChatListScreen));

    session.emitStatus(const Reconnecting(attempt: 1, retryIn: Duration.zero));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(strings.reconnecting), findsNothing);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    final title = find.descendant(
      of: find.byType(ChatListHeader),
      matching: find.text(strings.reconnecting),
    );
    expect(title, findsOneWidget);
    expect(find.text(strings.chatListTitle), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ChatListHeader),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    expect(tester.getRect(find.byType(ChatListHeader)), header);
    expect(tester.getRect(find.byType(ChatListScreen)), screen);

    session.emitStatus(const Connected());
    await tester.pumpAndSettle();
    expect(find.text(strings.reconnecting), findsNothing);
    expect(find.text(strings.chatListTitle), findsOneWidget);
  });
}
