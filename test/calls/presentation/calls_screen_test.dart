import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/app/presentation/home/home_tab_bar.dart';
import 'package:tinode_flutter_chat/src/calls/presentation/history/call_history_list.dart';
import 'package:tinode_flutter_chat/src/calls/presentation/history/call_history_tile.dart';
import 'package:tinode_flutter_chat/src/calls/presentation/history/calls_screen.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_screen.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_avatar.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_last_message_time.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_list_tile.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat_list/chat_title.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/photo_row.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/pump_tinode_chat.dart';
import '../../support/stored_calls.dart';

const icons = TinodeChatIcons();

const strings = TinodeChatStrings();

void main() {
  late FakeTinodeSession session;

  setUp(() {
    session = FakeTinodeSession(
      chats: [
        chat(bob, name: 'Bob', lastSeq: 2, read: 2, lastMessageAt: at(2)),
        chat(carol, name: 'Carol', lastSeq: 4, read: 4, lastMessageAt: at(4)),
      ],
      histories: {
        bob: [
          callMessage(bob, 1, audioOnly: true),
          callUpdate(bob, 2, 1, CallState.missed),
        ],
        carol: [
          callMessage(carol, 3, from: alice),
          callUpdate(
            carol,
            4,
            3,
            CallState.finished,
            from: alice,
            duration: const Duration(minutes: 4),
          ),
        ],
      },
    );
  });

  Future<void> openCalls(
    WidgetTester tester, {
    TinodeChatFeatures features = const TinodeChatFeatures(),
    ChatStoreOpener? stores,
  }) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      tabBar: true,
      features: features,
      storeOpener: stores,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(HomeTabBar),
        matching: find.text(strings.callsTitle),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder row(String name) => find.ancestor(
    of: find.text(name),
    matching: find.byType(CallHistoryTile),
  );

  Finder timeOf(Finder row) => find.byWidget(
    (find
                .descendant(of: row, matching: find.byType(PhotoRow))
                .evaluate()
                .single
                .widget
            as PhotoRow)
        .time,
  );

  testWidgets('scrolling near the end reads the next page', (tester) async {
    final stores = await tester.runAsync(
      () => storesWithCalls([
        for (var seq = 1; seq <= 120; seq++) callMessage(carol, seq),
      ]),
    );
    session = FakeTinodeSession(
      chats: [chat(carol, name: 'Carol', lastSeq: 120, lastMessageAt: at(120))],
    );
    await openCalls(tester, stores: stores);
    final oldest = find.byKey(const ValueKey((topic: carol, seq: 1)));
    expect(oldest, findsNothing);

    // The list's own, not the skeleton row's at its end.
    final list = find
        .descendant(
          of: find.byType(CallHistoryList),
          matching: find.byType(Scrollable),
        )
        .first;
    // Settling lets each page that lands ask for the next while it can.
    for (var i = 0; i < 40 && oldest.evaluate().isEmpty; i++) {
      await tester.drag(list, const Offset(0, -600));
      await tester.pumpAndSettle();
    }
    expect(oldest, findsOneWidget);
  });

  testWidgets('a screen taller than the calls read reads more at once', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(400, 12000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final stores = await tester.runAsync(
      () => storesWithCalls([
        for (var seq = 1; seq <= 120; seq++) callMessage(carol, seq),
      ]),
    );
    session = FakeTinodeSession(
      chats: [chat(carol, name: 'Carol', lastSeq: 120, lastMessageAt: at(120))],
    );

    await openCalls(tester, stores: stores);

    expect(find.byKey(const ValueKey((topic: carol, seq: 1))), findsOneWidget);
  });

  testWidgets('the calls show, newest first', (tester) async {
    await openCalls(tester);

    final rows = tester.widgetList<CallHistoryTile>(
      find.byType(CallHistoryTile),
    );
    expect(rows.map((r) => r.entry.topic), [carol, bob]);
    expect(
      find.descendant(
        of: row('Bob'),
        matching: find.text('${strings.voiceCall} · ${strings.callMissed}'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row('Carol'),
        matching: find.text('${strings.videoCall} · 4:00'),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(icons.missedCall), findsOneWidget);
    expect(find.byIcon(icons.outgoingCall), findsOneWidget);
    Color? nameColor(String name) =>
        DefaultTextStyle.of(tester.element(find.text(name))).style.color;
    final missedColor = ThemeData().colorScheme.error;
    expect(nameColor('Bob'), missedColor);
    expect(nameColor('Carol'), isNot(missedColor));
  });

  testWidgets('a call is laid out as a chat of the chat list', (tester) async {
    await openCalls(tester);

    // The chats tab is hidden behind the calls, still laid out.
    final chatRow = find.byType(ChatListTile, skipOffstage: false).first;
    final callRow = find.byType(CallHistoryTile).first;
    Rect inRow(Finder row, Type part) => tester
        .getRect(
          find.descendant(
            of: row,
            matching: find.byType(part, skipOffstage: false),
            skipOffstage: false,
          ),
        )
        .shift(-tester.getTopLeft(row));

    expect(tester.getSize(callRow), tester.getSize(chatRow));
    expect(inRow(callRow, ChatAvatar), inRow(chatRow, ChatAvatar));
    expect(
      inRow(callRow, ChatTitle).topLeft,
      inRow(chatRow, ChatTitle).topLeft,
    );
    expect(
      tester.getCenter(timeOf(callRow)).dy - tester.getTopLeft(callRow).dy,
      inRow(chatRow, ChatLastMessageTime).center.dy,
    );
  });

  testWidgets('the time takes no room from how the call went', (tester) async {
    tester.view
      ..physicalSize = const Size(393, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openCalls(tester);

    final how = tester.getRect(
      find.text('${strings.voiceCall} · ${strings.callMissed}'),
    );
    // The test font is wide enough to fill the line, under the time.
    expect(how.right, greaterThan(tester.getRect(timeOf(row('Bob'))).left));
  });

  testWidgets('a tap calls back by the same kind', (tester) async {
    await openCalls(tester);

    await tester.tap(find.text('Bob'));
    await tester.pump();

    expect(session.calls, contains('startCall $bob audio'));
  });

  testWidgets('a kind the host leaves out calls back by the other', (
    tester,
  ) async {
    await openCalls(
      tester,
      features: const TinodeChatFeatures(voiceCalls: false),
    );

    await tester.tap(find.text('Bob'));
    await tester.pump();

    expect(session.calls, contains('startCall $bob video'));
  });

  testWidgets('a call that fails says so above the tab bar', (tester) async {
    await openCalls(tester);
    session.failStartCall = const ConnectionClosedException('dropped');

    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();

    final message = find.descendant(
      of: find.byType(SnackBar).last,
      matching: find.byType(Text),
    );
    expect(message, findsOneWidget);
    expect(
      tester.getRect(message).bottom,
      lessThan(tester.getRect(find.byType(HomeTabBar)).top),
    );
  });

  testWidgets('the chat button opens the chat', (tester) async {
    await openCalls(tester);

    await tester.tap(
      find.descendant(
        of: row('Carol'),
        matching: find.byTooltip(strings.openChat),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('has no pull to refresh', (tester) async {
    await openCalls(tester);

    expect(find.byType(RefreshIndicator), findsNothing);
  });

  testWidgets('without calls it says so', (tester) async {
    session = FakeTinodeSession(chats: [chat(bob, name: 'Bob')]);
    await openCalls(tester);

    expect(find.text(strings.noCalls), findsOneWidget);
  });

  testWidgets('the calls scroll under the app bar, starting below it', (
    tester,
  ) async {
    await openCalls(tester);

    final bar = find.descendant(
      of: find.byType(CallsScreen),
      matching: find.byType(TinodeAppBar),
    );
    expect(
      tester.getTopLeft(find.byType(CallHistoryTile).first).dy,
      tester.getBottomLeft(bar).dy,
    );
    expect(
      tester
          .getTopLeft(
            find.descendant(
              of: find.byType(CallsScreen),
              matching: find.byType(ListView),
            ),
          )
          .dy,
      0,
    );
  });

  testWidgets('a lost link turns "Calls" into reconnecting', (tester) async {
    await openCalls(tester);

    session.emitStatus(const Reconnecting(attempt: 1, retryIn: Duration.zero));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    final appBar = find.descendant(
      of: find.byType(CallsScreen),
      matching: find.byType(TinodeAppBar),
    );
    expect(
      find.descendant(of: appBar, matching: find.text(strings.reconnecting)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: appBar, matching: find.text(strings.callsTitle)),
      findsNothing,
    );

    session.emitStatus(const Connected());
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: appBar, matching: find.text(strings.callsTitle)),
      findsOneWidget,
    );
  });
}
