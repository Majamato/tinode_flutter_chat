import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/call_bubble_content.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/back_button.dart';
import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/pump_tinode_chat.dart';
import '../../support/test_container.dart';

/// A chat whose loaded messages don't fill the screen can't be scrolled, so
/// it loads the older ones by itself.
void main() {
  /// What the server has of Bob's chat: messages 1 to 3, which the phone
  /// has too, 4 to 6, sent while it was offline, and call 7, missed.
  FakeTinodeSession server({int last = 8}) => FakeTinodeSession(
    chats: [
      chat(bob, name: 'Bob', lastSeq: last, read: last, lastMessageAt: at(9)),
    ],
    histories: {
      bob: [
        for (var seq = 1; seq <= 6; seq++) message(bob, seq),
        callMessage(bob, 7),
        callUpdate(bob, 8, 7, CallState.missed),
      ].where((m) => m.seq <= last).toList(),
    },
  );

  Future<void> pump(
    WidgetTester tester,
    FakeTinodeSession session, {
    ChatStoreOpener? stores,
  }) => pumpTinodeChat(
    tester,
    session,
    credentials: TinodeCredentials.token(session.token),
    storeOpener: stores,
    theme: TinodeChatTheme.materialTheme(),
  );

  Future<void> openBob(WidgetTester tester) async {
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
  }

  void expectWholeChat() {
    for (var seq = 1; seq <= 6; seq++) {
      expect(find.text('message $seq'), findsOneWidget);
    }
    expect(find.byType(CallBubbleContent), findsOneWidget);
  }

  /// A phone that has messages 1 to 3 and then only the call, which the
  /// call's own check fetched.
  Future<MemoryChatStoreOpener> phoneWithGap() async {
    final stores = MemoryChatStoreOpener();
    await stores.rememberUser(testConfig.server, alice);
    final store = await stores.open(testConfig.server, alice);
    await store.mergeChats([
      chat(bob, name: 'Bob', lastSeq: 8, read: 8, lastMessageAt: at(9)),
    ], stubs: false);
    await store.putMessages(bob, [
      for (var seq = 1; seq <= 3; seq++) message(bob, seq),
    ], covering: const SeqRange(1, 4));
    await store.putMessages(bob, [
      callMessage(bob, 7),
      callUpdate(bob, 8, 7, CallState.missed),
    ], covering: const SeqRange(7, 9));
    await store.close();
    return stores;
  }

  testWidgets('messages missed before a call show without a scroll', (
    tester,
  ) async {
    final session = server(last: 3);
    await pump(tester, session);
    await openBob(tester);
    await tester.tap(backButton());
    await tester.pumpAndSettle();

    session.emitStatus(
      const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
    );
    await tester.pumpAndSettle();
    session.histories[bob] = server().histories[bob]!;
    session
      ..emitStatus(const Connected())
      ..emitPresence(
        const PresMessage(
          topic: 'me',
          event: PresenceEvent.message,
          source: bob,
          seq: 7,
        ),
      );
    await tester.pumpAndSettle();
    expect(session.calls, contains('history $bob since 7'));

    await openBob(tester);

    expectWholeChat();
  });

  testWidgets('opened offline, the chat waits for the link to load them', (
    tester,
  ) async {
    final session = server()..reachable = false;
    await pump(tester, session, stores: await phoneWithGap());
    await openBob(tester);
    expect(find.byType(CallBubbleContent), findsOneWidget);
    expect(find.text('message 6'), findsNothing);
    expect(session.calls.where((c) => c.startsWith('history')), isEmpty);

    session.comeOnline();
    await tester.pumpAndSettle();

    expectWholeChat();
  });

  testWidgets('a short chat with nothing older asks for nothing', (
    tester,
  ) async {
    final session = server();
    await pump(tester, session);
    await openBob(tester);

    expectWholeChat();
    expect(session.calls.where((c) => c.contains(' before ')), isEmpty);
  });
}
