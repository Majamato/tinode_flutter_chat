import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/calls/domain/system_calls.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/read_only_notice.dart';
import 'package:tinode_flutter_chat/src/session/presentation/login_screen.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/fake_network_monitor.dart';
import '../../support/fake_system_calls.dart';
import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/pump_tinode_chat.dart';
import '../../support/test_container.dart';

const icons = TinodeChatIcons();

void main() {
  late FakeTinodeSession session;

  setUp(() {
    session = FakeTinodeSession(
      chats: [
        chat(bob, name: 'Bob', lastSeq: 2, read: 1, lastMessageAt: at(2)),
        chat(channel, name: 'News', lastSeq: 1, read: 1, mode: 'JRP'),
      ],
      histories: {
        bob: [
          message(bob, 1, text: 'Hi Alice'),
          message(bob, 2, text: 'Are you there?'),
        ],
        channel: [message(channel, 1, from: null, text: 'Welcome')],
      },
    );
  });

  testWidgets('logs in with the built-in form', (tester) async {
    LoginResult? loggedIn;
    await pumpTinodeChat(tester, session, onLoggedIn: (r) => loggedIn = r);
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'alice');
    await tester.enterText(find.byType(TextField).last, 'wrong');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('Wrong login or password.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'alice123');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Chats'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);
    expect(loggedIn?.token, session.token);
  });

  testWidgets('a rejected token shows the login form with the reason', (
    tester,
  ) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: const TinodeCredentials.token('expired'),
    );

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Wrong login or password.'), findsOneWidget);
  });

  testWidgets('opens a chat, sends and receives messages', (tester) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );
    expect(find.text('1'), findsOneWidget); // Bob's unread badge.

    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
    expect(find.text('Hi Alice'), findsOneWidget);
    expect(find.text('Are you there?'), findsOneWidget);
    expect(session.calls, contains('markRead $bob 2'));

    await tester.enterText(find.byType(TextField), 'Yes!');
    await tester.pump(); // The send button enables on the next frame.
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Yes!'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );

    session.emitMessage(message(bob, 4, text: 'Great'));
    await tester.pumpAndSettle();
    expect(find.text('Great'), findsOneWidget);

    await tester.tap(find.byTooltip('Back to chats'));
    await tester.pumpAndSettle();
    expect(find.text('Chats'), findsOneWidget);
    expect(find.text('1'), findsNothing);
    expect(session.calls, contains('detach $bob'));
  });

  testWidgets('shows the icons the host passes in', (tester) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      icons: const TinodeChatIcons(search: Icons.abc, newChat: Icons.add),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.abc), findsOneWidget);
    expect(find.byIcon(Icons.add), findsWidgets);
    expect(find.byIcon(icons.search), findsNothing);
  });

  testWidgets('a refused message shows as not sent and can be retried', (
    tester,
  ) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
    session.failPublish = const ServerException(403, 'denied');

    await tester.enterText(find.byType(TextField), 'Hello?');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
    expect(find.text('Hello?'), findsOneWidget);
    expect(find.byIcon(icons.failed), findsOneWidget);

    await tester.longPress(find.text('Hello?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byIcon(icons.failed), findsNothing);
    expect(find.text('Hello?'), findsOneWidget);
    expect(
      session.calls.where((c) => c == 'publish $bob Hello?'),
      hasLength(2),
    );
  });

  testWidgets('offline, a message waits with a clock and goes out later', (
    tester,
  ) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
    session.emitStatus(
      const Reconnecting(attempt: 1, retryIn: Duration(seconds: 5)),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'See you');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    expect(find.text('See you'), findsOneWidget);
    expect(find.byIcon(icons.sending), findsOneWidget);

    session.emitStatus(const Connected());
    await tester.pumpAndSettle();

    expect(find.byIcon(icons.sending), findsNothing);
    expect(find.text('See you'), findsOneWidget);
  });

  testWidgets('a long press deletes a message for me', (tester) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
    final text = session.histories[bob]!.last.content.text;

    await tester.longPress(find.text(text));
    await tester.pumpAndSettle();
    expect(find.text('Delete for everyone'), findsNothing);
    await tester.tap(find.text('Delete for me'));
    await tester.pumpAndSettle();

    expect(find.text(text), findsNothing);
    expect(session.calls, contains(startsWith('delete $bob')));
  });

  testWidgets('logging out without the tab bar shows the login screen', (
    tester,
  ) async {
    var loggedOut = 0;
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      onLoggedOut: () => loggedOut++,
    );

    await tester.tap(find.byType(PopupMenuButton<void>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(loggedOut, 1);
  });

  testWidgets('the host can log out through the controller', (tester) async {
    final controller = TinodeChatController();
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      controller: controller,
    );

    unawaited(controller.logOut());
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  group('push', () {
    testWidgets("registers the host's token, and each new one", (tester) async {
      await pumpTinodeChat(
        tester,
        session,
        credentials: TinodeCredentials.token(session.token),
        pushToken: 'fcm1',
      );
      expect(session.deviceToken, 'fcm1');

      await pumpTinodeChat(
        tester,
        session,
        credentials: TinodeCredentials.token(session.token),
        pushToken: 'fcm2',
      );
      expect(session.deviceToken, 'fcm2');
    });

    testWidgets('logging out removes the token from the server', (
      tester,
    ) async {
      final controller = TinodeChatController();
      await pumpTinodeChat(
        tester,
        session,
        credentials: TinodeCredentials.token(session.token),
        controller: controller,
        pushToken: 'fcm1',
      );

      unawaited(controller.logOut());
      await tester.pumpAndSettle();

      expect(session.deviceToken, isNull);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('the host opens a chat, e.g. from a notification', (
      tester,
    ) async {
      final controller = TinodeChatController();
      await pumpTinodeChat(
        tester,
        session,
        credentials: TinodeCredentials.token(session.token),
        controller: controller,
      );
      await tester.tap(find.text('News'));
      await tester.pumpAndSettle();

      controller.openChat(bob);
      await tester.pumpAndSettle();

      expect(find.text('Hi Alice'), findsOneWidget);
      await tester.tap(find.byTooltip('Back to chats'));
      await tester.pumpAndSettle();
      expect(find.text('Chats'), findsOneWidget);
    });

    testWidgets('a chat asked for before the widget opens after login', (
      tester,
    ) async {
      final controller = TinodeChatController()..openChat(bob);
      await pumpTinodeChat(tester, session, controller: controller);
      expect(find.byType(LoginScreen), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'alice');
      await tester.enterText(find.byType(TextField).last, 'alice123');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('Hi Alice'), findsOneWidget);
    });

    testWidgets("the platform is this device's unless the host set one", (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await pumpTinodeChat(tester, session);
      debugDefaultTargetPlatformOverride = null;
      expect(session.config?.platform, DevicePlatform.ios);

      await tester.pumpWidget(const SizedBox());
      await pumpTinodeChat(
        tester,
        session,
        config: testConfig.copyWith(platform: DevicePlatform.web),
      );
      expect(session.config?.platform, DevicePlatform.web);
    });
  });

  testWidgets('channel followers see a read-only notice', (tester) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );

    await tester.tap(find.text('News'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome'), findsOneWidget);
    expect(find.byType(ReadOnlyNotice), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a dropped connection offers to reconnect', (tester) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();

    session.dropConnection();
    await tester.pumpAndSettle();

    expect(
      find.text('The connection to the chat server was lost.'),
      findsOneWidget,
    );
    expect(find.text('Reconnect'), findsOneWidget);
    expect(find.text('Hi Alice'), findsNothing);
  });

  testWidgets('the chat says reconnecting while the link is restored', (
    tester,
  ) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
    );
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();

    session.emitStatus(
      const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Reconnecting…'), findsOneWidget);
    expect(find.text('Hi Alice'), findsOneWidget);

    session.emitStatus(const Connected());
    await tester.pumpAndSettle();
    expect(find.text('Reconnecting…'), findsNothing);
  });

  group('in the background', () {
    Future<void> setLifecycle(
      WidgetTester tester,
      List<AppLifecycleState> states,
    ) async {
      states.forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pump();
    }

    const hide = [AppLifecycleState.inactive, AppLifecycleState.hidden];
    const show = [AppLifecycleState.inactive, AppLifecycleState.resumed];

    testWidgets('the session is suspended after the grace period', (
      tester,
    ) async {
      await pumpTinodeChat(tester, session);
      await setLifecycle(tester, hide);

      await tester.pump(const Duration(seconds: 14));
      expect(session.calls, isNot(contains('suspend')));
      await tester.pump(const Duration(seconds: 1));
      expect(session.calls, contains('suspend'));

      await setLifecycle(tester, show);
      expect(session.calls.last, 'resume');
    });

    testWidgets('coming back within the grace keeps the socket', (
      tester,
    ) async {
      await pumpTinodeChat(tester, session);
      await setLifecycle(tester, hide);
      await tester.pump(const Duration(seconds: 5));
      await setLifecycle(tester, show);

      await tester.pump(const Duration(minutes: 1));
      expect(session.calls, isNot(contains('suspend')));
      expect(session.calls, contains('resume'));
    });

    group('an iPhone that started the app there', () {
      late FakeSystemCalls system;

      setUp(() => system = FakeSystemCalls());

      Future<void> start(WidgetTester tester) => pumpTinodeChat(
        tester,
        session,
        credentials: TinodeCredentials.token(session.token),
        systemCalls: system,
        reduceMotion: false,
        onScreen: false,
      );

      testWidgets(
        'connects once the user opens it',
        (tester) async {
          await start(tester);
          expect(session.calls, isEmpty);

          await setLifecycle(tester, show);
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('Bob'), findsOneWidget);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'takes a call without drawing a frame, and closes after it',
        (tester) async {
          await start(tester);
          session.histories[bob] = [
            DataMessage(
              topic: bob,
              seq: 9,
              from: bob,
              time: DateTime.utc(2026),
              head: const MessageHead(callState: CallState.started),
              content: DraftyContent(Drafty.videoCall()),
            ),
          ];

          system.emit(
            const SystemCallRinging(topic: bob, seq: 9, audioOnly: false),
          );
          // Lets time pass without a frame.
          await tester.binding.delayed(const Duration(seconds: 1));
          expect(session.calls, contains('call usrBob 9 ringing'));
          expect(session.calls, isNot(contains('attach me')));

          system.emit(const SystemCallEnded(topic: bob, seq: 9));
          expect(session.calls, contains('call usrBob 9 hangUp'));
          await tester.binding.delayed(const Duration(seconds: 15));
          expect(session.calls, contains('suspend'));
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );
    });
  });

  testWidgets('the host hears who may call, and again when it changes', (
    tester,
  ) async {
    final names = <Map<String, String>>[];
    final controller = TinodeChatController();
    await pumpTinodeChat(
      tester,
      session,
      controller: controller,
      credentials: TinodeCredentials.token(session.token),
      onCallerNames: names.add,
    );
    expect(names.last, {bob: 'Bob'});
    final before = names.length;

    session.chats.add(chat(carol, name: 'Carol', lastSeq: 1));
    session.emitPresence(
      const PresMessage(
        topic: 'me',
        event: PresenceEvent.message,
        source: carol,
      ),
    );
    await tester.pumpAndSettle();
    expect(names.last, {bob: 'Bob', carol: 'Carol'});
    expect(names, hasLength(before + 1));

    // The host forgets them then: none may come after.
    await controller.logOut();
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(names, hasLength(before + 1));
  });

  testWidgets('opening a chat tells the host it was read', (tester) async {
    final read = <String>[];
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      onChatRead: read.add,
    );
    expect(read, isEmpty);
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
    expect(read.toSet(), {bob});
  });

  group('network changes', () {
    late FakeNetworkMonitor network;

    Future<void> pumpLoggedIn(WidgetTester tester) {
      network = FakeNetworkMonitor();
      return pumpTinodeChat(
        tester,
        session,
        credentials: TinodeCredentials.token(session.token),
        network: network,
      );
    }

    List<String> resumes() =>
        session.calls.where((c) => c.startsWith('resume')).toList();

    testWidgets('probe a connected socket once reports settle', (tester) async {
      await pumpLoggedIn(tester);

      network.report(available: false);
      await tester.pump(const Duration(milliseconds: 500));
      network.report(available: true);
      await tester.pump(const Duration(milliseconds: 900));
      expect(resumes(), isEmpty);

      await tester.pump(const Duration(milliseconds: 100));
      expect(resumes(), ['resume probe 4s']);
    });

    testWidgets('while reconnecting, a network back retries at once', (
      tester,
    ) async {
      await pumpLoggedIn(tester);
      session.emitStatus(
        const Reconnecting(attempt: 2, retryIn: Duration.zero),
      );

      network.report(available: false);
      await tester.pump(const Duration(seconds: 2));
      expect(resumes(), isEmpty);

      network.report(available: true);
      await tester.pump(const Duration(seconds: 1));
      expect(resumes(), ['resume']);
    });

    testWidgets('a suspended session is not woken', (tester) async {
      await pumpLoggedIn(tester);
      session.emitStatus(const Suspended());

      network.report(available: true);
      await tester.pump(const Duration(seconds: 2));
      expect(resumes(), isEmpty);
    });

    testWidgets('a failing monitor is ignored', (tester) async {
      await pumpLoggedIn(tester);

      network.fail(Exception('no NetworkManager'));
      await tester.pump();
      network.report(available: true);
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Bob'), findsOneWidget);
      expect(resumes(), ['resume probe 4s']);
    });
  });

  testWidgets('removing the widget closes the session', (tester) async {
    await pumpTinodeChat(tester, session);

    await tester.pumpWidget(const SizedBox());

    expect(session.isClosed, isTrue);
  });
}
