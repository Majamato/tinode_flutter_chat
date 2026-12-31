import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/pump_tinode_chat.dart';

void main() {
  const tenMinutes = ServerInfo(version: '0.25', raw: {'msgDelAge': 600});

  /// Opens the actions of a message of [age] from [from], in the chat [topic]
  /// where the user has [mode].
  Future<FakeTinodeSession> hold(
    WidgetTester tester, {
    required Duration age,
    required ServerInfo server,
    String mode = 'JRWPSD',
    String topic = bob,
    String from = alice,
  }) async {
    final sentAt = clock.now().toUtc().subtract(age);
    final session = FakeTinodeSession(
      serverInfo: server,
      chats: [
        chat(
          topic,
          name: 'Bob',
          lastSeq: 1,
          read: 1,
          lastMessageAt: sentAt,
          mode: mode,
        ),
      ],
      histories: {
        topic: [message(topic, 1, from: from, text: 'Oops', time: sentAt)],
      },
    );
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Oops'));
    await tester.pumpAndSettle();
    expect(find.text('Delete for me'), findsOneWidget);
    return session;
  }

  final forEveryone = find.text('Delete for everyone');

  testWidgets('a new message can be deleted for everyone', (tester) async {
    final session = await hold(
      tester,
      age: const Duration(minutes: 5),
      server: tenMinutes,
    );
    await tester.tap(forEveryone);
    await tester.pumpAndSettle();

    expect(find.text('Oops'), findsNothing);
    expect(session.calls, contains('delete $bob 1-2 hard'));
  });

  testWidgets("not the other person's, in a direct chat", (tester) async {
    await hold(
      tester,
      age: const Duration(minutes: 1),
      server: tenMinutes,
      from: bob,
    );
    expect(forEveryone, findsNothing);
  });

  testWidgets("a member's, by the group's owner", (tester) async {
    await hold(
      tester,
      age: const Duration(minutes: 1),
      server: tenMinutes,
      mode: 'JRWPASDO',
      topic: friends,
      from: bob,
    );
    expect(forEveryone, findsOneWidget);
  });

  testWidgets('one past the limit cannot, not even by the owner', (
    tester,
  ) async {
    await hold(
      tester,
      age: const Duration(minutes: 11),
      server: tenMinutes,
      mode: 'JRWPASDO',
    );
    expect(forEveryone, findsNothing);
  });

  testWidgets('the action goes when the time is up', (tester) async {
    await hold(tester, age: const Duration(minutes: 9), server: tenMinutes);
    expect(forEveryone, findsOneWidget);

    await tester.pump(const Duration(minutes: 1));
    await tester.pump();
    expect(forEveryone, findsNothing);
    expect(find.text('Delete for me'), findsOneWidget);
  });

  testWidgets('without a limit, any message can', (tester) async {
    await hold(
      tester,
      age: const Duration(days: 400),
      server: const ServerInfo(version: '0.25', raw: {'msgDelAge': 0}),
    );
    expect(forEveryone, findsOneWidget);
  });

  testWidgets('none can before the server has said its limit', (tester) async {
    await hold(
      tester,
      age: const Duration(minutes: 1),
      server: ServerInfo.unknown,
    );
    expect(forEveryone, findsNothing);
  });

  testWidgets('none can without the permission', (tester) async {
    await hold(
      tester,
      age: const Duration(minutes: 1),
      server: tenMinutes,
      mode: 'JRWPS',
    );
    expect(forEveryone, findsNothing);
  });
}
