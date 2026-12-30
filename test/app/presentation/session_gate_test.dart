import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/src/session/data/tinode_session.dart';
import 'package:tinode_flutter_chat/src/session/presentation/connecting_view.dart';
import 'package:tinode_flutter_chat/src/session/presentation/login_screen.dart';
import 'package:tinode_flutter_chat/src/session/presentation/session_error_view.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/fake_network_monitor.dart';
import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/pump_tinode_chat.dart';
import '../../support/test_container.dart';

const strings = TinodeChatStrings();
const unreachable = ServerUnreachableException('refused');

void main() {
  late FakeTinodeSession session;

  setUp(
    () => session = FakeTinodeSession(
      chats: [chat(bob, name: 'Bob', lastSeq: 1, lastMessageAt: at(1))],
    ),
  );

  Finder field(String label) => find.widgetWithText(TextField, label);
  final spinner = find.byType(CircularProgressIndicator);
  final login = find.byType(LoginScreen);
  final skeleton = find.byType(ConnectingView);
  final chats = find.text(strings.chatListTitle);

  group('with nobody logged in', () {
    late Completer<void> hold;
    late bool reachable;
    late int attempts;

    setUp(() {
      reachable = true;
      attempts = 0;
    });

    /// Connects once [hold] completes, if the server is [reachable] then.
    /// [hold] is made here, in the widget test's zone: one from `setUp` would
    /// complete outside its fake time.
    Future<FakeTinodeSession> connector(TinodeConfig config) async {
      if (attempts++ == 0) {
        hold = Completer();
      }
      await hold.future;
      return reachable ? session : throw unreachable;
    }

    Future<void> signIn(WidgetTester tester) async {
      await tester.enterText(field(strings.loginField), 'alice');
      await tester.enterText(field(strings.passwordField), 'alice123');
      await tester.tap(find.widgetWithText(FilledButton, strings.signIn));
      await tester.pump();
    }

    Future<void> fillSignUp(WidgetTester tester) async {
      await tester.tap(find.text(strings.signUpTab));
      await tester.pumpAndSettle();
      await tester.enterText(field('${strings.displayNameField} *'), 'Carol');
      await tester.enterText(field('${strings.signUpLoginField} *'), 'carol');
      await tester.enterText(field('${strings.passwordField} *'), 'carol123');
      await tester.enterText(
        field('${strings.confirmPasswordField} *'),
        'carol123',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, strings.signUp));
      await tester.pump();
    }

    testWidgets('the login screen shows before the server answers', (
      tester,
    ) async {
      await pumpTinodeChat(tester, session, connector: connector);
      expect(login, findsOneWidget);
      expect(skeleton, findsNothing);
      expect(attempts, 1, reason: 'it connects meanwhile');

      await tester.enterText(field(strings.loginField), 'alice');
      hold.complete();
      await tester.pumpAndSettle();

      expect(login, findsOneWidget);
      expect(find.text('alice'), findsOneWidget, reason: 'the text stays');
      expect(attempts, 1);
    });

    testWidgets('signing in waits for the connection', (tester) async {
      await pumpTinodeChat(tester, session, connector: connector);
      await signIn(tester);
      expect(spinner, findsOneWidget);
      expect(session.calls, isEmpty);

      hold.complete();
      await tester.pumpAndSettle();

      expect(session.calls, contains('loginBasic alice'));
      expect(chats, findsOneWidget);
      expect(attempts, 1);
    });

    testWidgets('an unreachable server shows on signing in, which retries', (
      tester,
    ) async {
      reachable = false;
      await pumpTinodeChat(tester, session, connector: connector);
      hold.complete();
      await tester.pumpAndSettle();
      expect(login, findsOneWidget);
      expect(find.byType(SessionErrorView), findsNothing);
      expect(find.text(strings.unreachable), findsNothing);

      await signIn(tester);
      await tester.pumpAndSettle();
      expect(login, findsOneWidget);
      expect(find.text(strings.unreachable), findsOneWidget);
      expect(attempts, 2);

      reachable = true;
      await tester.tap(find.widgetWithText(FilledButton, strings.signIn));
      await tester.pumpAndSettle();
      expect(chats, findsOneWidget);
      expect(attempts, 3);
    });

    testWidgets('a connection lost on the login screen is opened again', (
      tester,
    ) async {
      final next = FakeTinodeSession(chats: session.chats);
      await pumpTinodeChat(
        tester,
        session,
        connector: (config) async => attempts++ == 0 ? session : next,
      );
      session.dropConnection();
      await tester.pumpAndSettle();
      expect(login, findsOneWidget);

      await signIn(tester);
      await tester.pumpAndSettle();
      expect(next.calls, contains('loginBasic alice'));
      expect(chats, findsOneWidget);
    });

    testWidgets('a network that comes back connects again', (tester) async {
      reachable = false;
      session.requireEmails();
      final network = FakeNetworkMonitor();
      await pumpTinodeChat(
        tester,
        session,
        connector: connector,
        network: network,
      );
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.text(strings.forgotPassword), findsNothing);

      reachable = true;
      network.report(available: false);
      await tester.pump(const Duration(seconds: 1));
      expect(attempts, 1);

      network.report(available: true);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(login, findsOneWidget);
      expect(find.text(strings.forgotPassword), findsOneWidget);
    });

    testWidgets('signing up waits for the connection', (tester) async {
      await pumpTinodeChat(tester, session, connector: connector);
      await fillSignUp(tester);
      expect(spinner, findsOneWidget);

      hold.complete();
      await tester.pumpAndSettle();
      expect(session.calls, contains('createAccount carol Carol'));
      expect(chats, findsOneWidget);
    });

    testWidgets('a sign-up sent before the server asked for an email waits '
        'for it', (tester) async {
      session.requireEmails();
      await pumpTinodeChat(
        tester,
        session,
        connector: connector,
        features: const TinodeChatFeatures(signUpEmail: false),
      );
      await fillSignUp(tester);

      hold.complete();
      await tester.pumpAndSettle();
      expect(session.calls, isNot(contains(startsWith('createAccount'))));
      expect(spinner, findsNothing);
      expect(field('${strings.emailField} *'), findsOneWidget);
      expect(find.text('carol'), findsOneWidget);
    });

    testWidgets('a password reset waits for the connection', (tester) async {
      await pumpTinodeChat(
        tester,
        session,
        connector: connector,
        features: const TinodeChatFeatures(
          passwordReset: PasswordResetMode.always,
        ),
      );
      await tester.tap(find.text(strings.forgotPassword));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'alice@example.com');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(spinner, findsOneWidget);

      hold.complete();
      await tester.pumpAndSettle();
      expect(session.calls, contains('requestPasswordReset alice@example.com'));
      expect(field(strings.resetCodeField), findsOneWidget);
    });
  });

  group('leaving the chats, while the next connection is not up', () {
    Future<void> pump(WidgetTester tester, TinodeChatController controller) {
      var first = true;
      return pumpTinodeChat(
        tester,
        session,
        credentials: TinodeCredentials.token(session.token),
        controller: controller,
        connector: (_) {
          final connected = first;
          first = false;
          return connected ? Future.value(session) : Completer<Never>().future;
        },
      );
    }

    testWidgets('logging out goes straight to the login screen', (
      tester,
    ) async {
      final controller = TinodeChatController();
      await pump(tester, controller);
      expect(chats, findsOneWidget);

      unawaited(controller.logOut());
      await tester.pumpAndSettle();
      expect(login, findsOneWidget);
      expect(skeleton, findsNothing);
    });

    testWidgets('so does a login that the server refuses', (tester) async {
      await pump(tester, TinodeChatController());

      session.emitStatus(
        const Disconnected(cause: ServerException(401, 'expired')),
      );
      await tester.pumpAndSettle();
      expect(login, findsOneWidget);
      expect(skeleton, findsNothing);
    });
  });

  group('a logged-in user never sees the login screen for the network', () {
    var loggedOut = false;

    setUp(() => loggedOut = false);

    /// The device of a user whose chats it keeps.
    Future<MemoryChatStoreOpener> keptChats() async {
      final stores = MemoryChatStoreOpener();
      await stores.rememberUser(testConfig.server, session.userId);
      final store = await stores.open(testConfig.server, session.userId);
      await store.mergeChats(session.chats, stubs: false);
      await store.close();
      return stores;
    }

    Future<void> pump(
      WidgetTester tester, {
      ChatStoreOpener? storeOpener,
      SessionConnector? connector,
      FakeNetworkMonitor? network,
    }) => pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      storeOpener: storeOpener,
      connector: connector,
      network: network,
      onLoggedOut: () => loggedOut = true,
    );

    /// Lets a minute pass, checking every step.
    Future<void> expectNoLogin(WidgetTester tester) async {
      for (var i = 0; i < 60; i++) {
        expect(login, findsNothing);
        await tester.pump(const Duration(seconds: 1));
      }
      expect(login, findsNothing);
      expect(loggedOut, isFalse);
    }

    testWidgets('with chats on the device, they show', (tester) async {
      session.reachable = false;
      await pump(tester, storeOpener: await keptChats());
      expect(find.text('Bob'), findsOneWidget);
      expect(skeleton, findsNothing);
      await expectNoLogin(tester);
      expect(find.text('Bob'), findsOneWidget);
    });

    testWidgets('without them, an unreachable server offers to reconnect', (
      tester,
    ) async {
      final network = FakeNetworkMonitor();
      var reachable = false;
      await pump(
        tester,
        connector: (_) async => reachable ? session : throw unreachable,
        network: network,
      );
      expect(find.byType(SessionErrorView), findsOneWidget);
      network.report(available: true);
      await expectNoLogin(tester);

      reachable = true;
      await tester.tap(find.text(strings.reconnect));
      await tester.pumpAndSettle();
      expect(chats, findsOneWidget);
    });

    testWidgets('without them, a server that never answers keeps the '
        'skeleton', (tester) async {
      await pump(tester, connector: (_) => Completer<Never>().future);
      expect(skeleton, findsOneWidget);
      await expectNoLogin(tester);
    });

    testWidgets('a link that drops later keeps the chats', (tester) async {
      await pump(tester, storeOpener: await keptChats());
      session.emitStatus(
        const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
      );
      await expectNoLogin(tester);
      expect(find.text('Bob'), findsOneWidget);
    });

    testWidgets('a link that ends for good offers to reconnect', (
      tester,
    ) async {
      await pump(tester, storeOpener: await keptChats());
      session.dropConnection();
      await tester.pumpAndSettle();
      expect(find.byType(SessionErrorView), findsOneWidget);
      await expectNoLogin(tester);
    });
  });
}
