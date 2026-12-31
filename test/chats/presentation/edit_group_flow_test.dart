import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_header.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_info/chat_info_screen.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_info/edit_group_screen.dart';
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
        chat('grpOther', name: 'Other', lastSeq: 1, lastMessageAt: at(3)),
      ],
      histories: {
        for (final topic in [bob, friends, 'grpOther'])
          topic: [message(topic, 1)],
      },
    );
  });

  Future<void> openInfo(
    WidgetTester tester,
    String title, {
    FakeAttachmentPicker? picker,
  }) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      attachmentPicker: picker,
    );
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(ChatHeader), matching: find.text(title)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChatInfoScreen), findsOneWidget);
  }

  Future<void> openEdit(
    WidgetTester tester, {
    FakeAttachmentPicker? picker,
  }) async {
    await openInfo(tester, 'Friends', picker: picker);
    await tester.tap(find.byTooltip(strings.editGroup));
    await tester.pumpAndSettle();
    expect(find.byType(EditGroupScreen), findsOneWidget);
  }

  Finder save() => find.widgetWithText(TextButton, strings.save);

  for (final (title, who) in [
    ('Other', 'a member who does not own the group'),
    ('Bob', 'a direct chat'),
  ]) {
    testWidgets('$who gets no edit button', (tester) async {
      await openInfo(tester, title);
      expect(find.byTooltip(strings.editGroup), findsNothing);
    });
  }

  testWidgets('the owner renames the group, everywhere at once', (
    tester,
  ) async {
    await openEdit(tester);
    expect(find.widgetWithText(TextField, 'Friends'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Hikers');
    await tester.pump();
    await tester.tap(save());
    await tester.pumpAndSettle();

    expect(find.byType(EditGroupScreen), findsNothing);
    expect(session.calls, contains('updateGroup $friends Hikers'));
    expect(find.text('Hikers'), findsOneWidget);

    await tester.tap(backButton());
    await tester.pumpAndSettle();
    expect(find.text('Hikers'), findsOneWidget);
    expect(find.text('Friends'), findsNothing);
  });

  testWidgets('a new photo previews, and goes only with Save', (tester) async {
    final picker = FakeAttachmentPicker(hasCamera: false)
      ..next = pickedFile(
        'hills.png',
        pngBytes,
        mimeType: 'image/png',
        isImage: true,
      );
    await openEdit(tester, picker: picker);
    await tester.tap(find.byTooltip(strings.groupPhoto));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(session.calls, isNot(contains(startsWith('upload'))));

    await tester.tap(save());
    await tester.pumpAndSettle();
    expect(
      session.calls,
      containsAllInOrder(['upload hills.jpg', 'updateGroup $friends Friends']),
    );
    expect(find.byType(EditGroupScreen), findsNothing);
  });

  testWidgets('a blank name cannot be saved', (tester) async {
    await openEdit(tester);
    await tester.enterText(find.byType(TextField), '  ');
    await tester.pump();
    expect(tester.widget<TextButton>(save()).onPressed, isNull);
  });

  testWidgets('back, or Save with nothing changed, asks the server nothing', (
    tester,
  ) async {
    await openEdit(tester);
    await tester.enterText(find.byType(TextField), 'Hikers');
    await tester.pump();
    await tester.tap(backButton());
    await tester.pumpAndSettle();
    expect(find.byType(EditGroupScreen), findsNothing);
    expect(find.text('Friends'), findsOneWidget);

    await tester.tap(find.byTooltip(strings.editGroup));
    await tester.pumpAndSettle();
    await tester.tap(save());
    await tester.pumpAndSettle();
    expect(find.byType(EditGroupScreen), findsNothing);
    expect(session.calls, isNot(contains(startsWith('updateGroup'))));
  });

  testWidgets('going back while it saves goes back once', (tester) async {
    final hold = session.holdUpdateGroup = Completer<void>();
    await openEdit(tester);
    await tester.enterText(find.byType(TextField), 'Hikers');
    await tester.pump();
    await tester.tap(save());
    await tester.pump();
    await tester.tap(backButton());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    hold.complete();
    await tester.pumpAndSettle();

    expect(find.byType(EditGroupScreen), findsNothing);
    expect(find.byType(ChatInfoScreen), findsOneWidget);
    expect(find.text('Hikers'), findsOneWidget);
  });

  testWidgets('a refusal says so and keeps what was typed', (tester) async {
    session.failUpdateGroup = const ServerException(403, 'denied');
    await openEdit(tester);
    await tester.enterText(find.byType(TextField), 'Hikers');
    await tester.pump();
    await tester.tap(save());
    await tester.pumpAndSettle();

    expect(find.text(strings.rejected), findsOneWidget);
    expect(find.byType(EditGroupScreen), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Hikers'), findsOneWidget);
  });
}
