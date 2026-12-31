import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_header.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_info/chat_info_screen.dart';
import 'package:tinode_flutter_chat/src/new_chat/application/find_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/presentation/add_to_group_screen.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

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
        chat(carol, name: 'Carol', lastSeq: 1, lastMessageAt: at(2)),
        chat(
          friends,
          name: 'Friends',
          lastSeq: 1,
          lastMessageAt: at(3),
          mode: 'JRWPASDO',
        ),
        chat(
          'grpClosed',
          name: 'Closed',
          lastSeq: 1,
          lastMessageAt: at(4),
          mode: 'JRWP',
        ),
      ],
      histories: {
        for (final topic in [bob, carol, friends, 'grpClosed'])
          topic: [message(topic, 1)],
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
    await tester.tap(
      find.descendant(of: find.byType(ChatHeader), matching: find.text(title)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChatInfoScreen), findsOneWidget);
  }

  Future<void> openAdd(WidgetTester tester) async {
    await openInfo(tester, 'Friends');
    await tester.tap(find.text(strings.addMembersHint));
    await tester.pumpAndSettle();
    expect(find.byType(AddToGroupScreen), findsOneWidget);
  }

  Finder addButton() => find.widgetWithText(TextButton, strings.add);

  for (final title in ['Closed', 'Bob']) {
    testWidgets('$title offers no adding', (tester) async {
      await openInfo(tester, title);
      expect(find.text(strings.addMembersHint), findsNothing);
    });
  }

  testWidgets('adds a person, who then shows among the members', (
    tester,
  ) async {
    await openAdd(tester);
    expect(tester.widget<TextButton>(addButton()).onPressed, isNull);

    await tester.tap(find.text('Carol'));
    await tester.pumpAndSettle();
    await tester.tap(addButton());
    await tester.pumpAndSettle();

    expect(session.addedMembers[friends], [carol]);
    expect(find.byType(AddToGroupScreen), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ChatInfoScreen),
        matching: find.text('Carol'),
      ),
      findsOneWidget,
    );

    // The next time she is marked, and nobody is picked.
    await tester.tap(find.text(strings.addMembersHint));
    await tester.pumpAndSettle();
    expect(find.text(strings.alreadyInGroup), findsNWidgets(2));
    expect(find.text(strings.selectedCount(1)), findsNothing);
  });

  testWidgets('who is in the group already says so and cannot be picked', (
    tester,
  ) async {
    await openAdd(tester);
    expect(find.text(strings.alreadyInGroup), findsOneWidget);

    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
    expect(find.text(strings.selectedCount(1)), findsNothing);
    expect(tester.widget<TextButton>(addButton()).onPressed, isNull);
  });

  testWidgets('finds and adds someone without a chat', (tester) async {
    session.found['dave,basic:dave'] = [
      const FoundTopic(
        topic: 'usrDave',
        public: Profile(name: 'Dave'),
      ),
    ];
    await openAdd(tester);
    await tester.enterText(find.byType(TextField), 'dave');
    await tester.pump(findDebounce);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dave'));
    await tester.pumpAndSettle();
    await tester.tap(addButton());
    await tester.pumpAndSettle();
    expect(session.addedMembers[friends], ['usrDave']);
    expect(find.text('Dave'), findsOneWidget);
  });

  testWidgets('a refusal says so and stays, with them still picked', (
    tester,
  ) async {
    session.refuseMembers.add(carol);
    await openAdd(tester);
    await tester.tap(find.text('Carol'));
    await tester.pumpAndSettle();
    await tester.tap(addButton());
    await tester.pumpAndSettle();

    expect(find.text(strings.membersNotAdded), findsOneWidget);
    expect(find.byType(AddToGroupScreen), findsOneWidget);
    expect(find.text(strings.selectedCount(1)), findsOneWidget);
  });
}
