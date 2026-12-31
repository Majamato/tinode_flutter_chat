import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/attach_button.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/editing_bar.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/pump_tinode_chat.dart';

const icons = TinodeChatIcons();

void main() {
  late FakeTinodeSession session;

  setUp(() {
    session = FakeTinodeSession(
      chats: [
        chat(bob, name: 'Bob', lastSeq: 3, read: 3, lastMessageAt: at(3)),
      ],
      histories: {
        bob: [
          message(bob, 1, text: 'Hi Alice'),
          message(bob, 2, from: alice, text: 'See you at noo'),
          DataMessage(
            topic: bob,
            seq: 3,
            from: alice,
            time: at(3),
            content: const DraftyContent(Drafty(text: 'formatted')),
          ),
        ],
      },
    );
  });

  Future<void> openBob(
    WidgetTester tester, {
    TinodeBubbleBuilder? bubbleBuilder,
  }) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      bubbleBuilder: bubbleBuilder,
    );
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
  }

  Future<void> hold(WidgetTester tester, String text) async {
    await tester.longPress(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> startEditing(WidgetTester tester, String text) async {
    await hold(tester, text);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
  }

  TextEditingController field(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!;

  testWidgets('the new text replaces the old, marked as edited', (
    tester,
  ) async {
    await openBob(tester);
    await startEditing(tester, 'See you at noo');

    expect(find.byType(EditingBar), findsOneWidget);
    expect(field(tester).text, 'See you at noo');
    expect(tester.testTextInput.isVisible, isTrue);
    expect(find.byType(AttachButton), findsNothing);

    await tester.enterText(find.byType(TextField), 'See you at noon');
    await tester.pump();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    expect(find.byType(EditingBar), findsNothing);
    expect(find.byType(AttachButton), findsOneWidget);
    expect(field(tester).text, isEmpty);
    expect(find.text('See you at noo'), findsNothing);
    expect(find.text('See you at noon'), findsOneWidget);
    expect(find.textContaining('Edited '), findsOneWidget);
    expect(session.publishHeads.single?['replace'], ':2');
    expect(session.calls, isNot(contains(startsWith('typing'))));

    // A second edit names the message itself, not the first edit.
    await startEditing(tester, 'See you at noon');
    await tester.enterText(find.byType(TextField), 'See you at one');
    await tester.pump();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(session.publishHeads.last?['replace'], ':2');
    expect(find.text('See you at one'), findsOneWidget);
  });

  testWidgets('cancelling brings back what was being written', (tester) async {
    await openBob(tester);
    await tester.enterText(find.byType(TextField), 'By the way');
    await startEditing(tester, 'See you at noo');
    await tester.enterText(find.byType(TextField), 'Something else');
    await tester.pump();

    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(EditingBar), findsNothing);
    expect(field(tester).text, 'By the way');
    expect(find.text('See you at noo'), findsOneWidget);
    expect(session.publishHeads, isEmpty);
  });

  testWidgets('blank text is not saved, unchanged text sends nothing', (
    tester,
  ) async {
    await openBob(tester);
    await startEditing(tester, 'See you at noo');

    await tester.enterText(find.byType(TextField), '  ');
    await tester.pump();
    expect(find.byIcon(icons.microphone), findsNothing);
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(EditingBar), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'See you at noo ');
    await tester.pump();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(EditingBar), findsNothing);
    expect(session.publishHeads, isEmpty);
    expect(find.textContaining('Edited '), findsNothing);
  });

  testWidgets("others' messages and formatted ones offer no edit", (
    tester,
  ) async {
    await openBob(tester);
    for (final text in ['Hi Alice', 'formatted']) {
      await hold(tester, text);
      expect(find.text('Delete for me'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a refused edit shows, and can be sent again or dropped', (
    tester,
  ) async {
    await openBob(tester);
    session.failPublish = const ServerException(403, 'denied');
    await startEditing(tester, 'See you at noo');
    await tester.enterText(find.byType(TextField), 'See you at noon');
    await tester.pump();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    expect(find.text('See you at noon'), findsOneWidget);
    expect(find.byIcon(icons.failed), findsOneWidget);

    session.failPublish = const ServerException(403, 'denied');
    await hold(tester, 'See you at noon');
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byIcon(icons.failed), findsOneWidget);

    await hold(tester, 'See you at noon');
    await tester.tap(find.text('Discard edit'));
    await tester.pumpAndSettle();
    expect(find.text('See you at noo'), findsOneWidget);
    expect(find.byIcon(icons.failed), findsNothing);
  });

  testWidgets('it ends when the message is deleted', (tester) async {
    await openBob(tester);
    await startEditing(tester, 'See you at noo');

    // Also a long press works while editing.
    await tester.longPress(find.text('See you at noo').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete for me'));
    await tester.pumpAndSettle();

    expect(find.byType(EditingBar), findsNothing);
    expect(field(tester).text, isEmpty);
  });

  testWidgets("another's edit arrives, and a host's bubble knows", (
    tester,
  ) async {
    final seen = <int?, TinodeBubble>{};
    await openBob(
      tester,
      bubbleBuilder: (context, bubble, child) {
        seen[bubble.seq] = bubble;
        return child;
      },
    );
    expect(seen[1]!.edited, isFalse);

    session.emitMessage(
      DataMessage(
        topic: bob,
        seq: 4,
        from: bob,
        time: at(4),
        head: const MessageHead(replaces: ':1'),
        content: const PlainText('Hello Alice'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hi Alice'), findsNothing);
    expect(find.text('Hello Alice'), findsOneWidget);
    expect((seen[1]!.edited, seen[1]!.text), (true, 'Hello Alice'));
  });
}
