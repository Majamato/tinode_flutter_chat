import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/src/session/presentation/confirm_email_screen.dart';
import 'package:tinode_flutter_chat/src/session/presentation/login_screen.dart';
import 'package:tinode_flutter_chat/src/session/presentation/password_reset_screen.dart';
import 'package:tinode_flutter_chat/src/session/presentation/sign_up_form.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/back_button.dart';
import '../../support/fake_tinode_session.dart';
import '../../support/pump_tinode_chat.dart';

const strings = TinodeChatStrings();
final nameField = '${strings.displayNameField} *';
final signUpLoginField = '${strings.signUpLoginField} *';
final signUpPasswordField = '${strings.passwordField} *';
final signUpConfirmField = '${strings.confirmPasswordField} *';

void main() {
  late FakeTinodeSession session;

  setUp(() => session = FakeTinodeSession());

  Finder field(String label) => find.widgetWithText(TextField, label);

  group('sign up', () {
    Future<void> openSignUp(WidgetTester tester) async {
      await tester.tap(find.text(strings.signUpTab));
      await tester.pumpAndSettle();
      expect(find.byType(SignUpForm), findsOneWidget);
    }

    testWidgets('creates the account and opens the chat list', (tester) async {
      LoginResult? loggedIn;
      await pumpTinodeChat(tester, session, onLoggedIn: (r) => loggedIn = r);
      await openSignUp(tester);

      final button = find.widgetWithText(FilledButton, strings.signUp);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.enterText(field(nameField), 'Carol');
      await tester.enterText(field(signUpLoginField), 'carol');
      await tester.enterText(field(signUpPasswordField), 'carol123');
      await tester.enterText(field(signUpConfirmField), 'carol123');
      await tester.pump();
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(session.calls, contains('createAccount carol Carol'));
      expect(find.text(strings.chatListTitle), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(loggedIn?.token, session.token);
    });

    testWidgets('marks the required fields and asks for an optional email', (
      tester,
    ) async {
      await pumpTinodeChat(tester, session);
      await openSignUp(tester);

      expect(field(nameField), findsOneWidget);
      expect(field(signUpLoginField), findsOneWidget);
      expect(find.text(strings.signUpLoginHelper), findsOneWidget);
      expect(field(signUpPasswordField), findsOneWidget);
      expect(field(signUpConfirmField), findsOneWidget);
      expect(field(strings.emailOptionalField), findsOneWidget);
    });

    testWidgets('the host can leave the optional email out', (tester) async {
      await pumpTinodeChat(
        tester,
        session,
        features: const TinodeChatFeatures(signUpEmail: false),
      );
      await openSignUp(tester);
      expect(field(strings.emailOptionalField), findsNothing);

      await tester.enterText(field(nameField), 'Carol');
      await tester.enterText(field(signUpLoginField), 'carol');
      await tester.enterText(field(signUpPasswordField), 'carol123');
      await tester.enterText(field(signUpConfirmField), 'carol123');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(session.calls, contains('createAccount carol Carol'));
      expect(find.text(strings.chatListTitle), findsOneWidget);
    });

    testWidgets('passwords that differ say so and send nothing', (
      tester,
    ) async {
      await pumpTinodeChat(
        tester,
        session,
        features: const TinodeChatFeatures(signUpEmail: false),
      );
      await openSignUp(tester);

      final button = find.widgetWithText(FilledButton, strings.signUp);
      await tester.enterText(field(nameField), 'Carol');
      await tester.enterText(field(signUpLoginField), 'carol');
      await tester.enterText(field(signUpPasswordField), 'carol123');
      await tester.pump();
      expect(find.text(strings.passwordsDontMatch), findsNothing);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);

      await tester.enterText(field(signUpConfirmField), 'carol124');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text(strings.passwordsDontMatch), findsOneWidget);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(session.calls, isNot(contains(startsWith('createAccount'))));

      await tester.enterText(field(signUpConfirmField), 'carol123');
      await tester.pump();
      expect(find.text(strings.passwordsDontMatch), findsNothing);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(session.accounts['carol'], 'carol123');
    });

    testWidgets('a login under the minimum says so in red and is not sent', (
      tester,
    ) async {
      await pumpTinodeChat(
        tester,
        session,
        features: const TinodeChatFeatures(
          signUpEmail: false,
          minLoginLength: 4,
        ),
      );
      await openSignUp(tester);
      final minimum = strings.minLengthHelper(4);
      String? error() => tester
          .widget<TextField>(field(signUpLoginField))
          .decoration!
          .errorText;
      expect(
        find.text('$minimum. ${strings.signUpLoginHelper}'),
        findsOneWidget,
      );

      final button = find.widgetWithText(FilledButton, strings.signUp);
      await tester.enterText(field(nameField), 'Ana');
      await tester.enterText(field(signUpLoginField), 'ana ');
      await tester.pumpAndSettle();
      // Not while the user is still typing.
      expect(error(), isNull);

      await tester.enterText(field(signUpPasswordField), 'ana12345');
      await tester.enterText(field(signUpConfirmField), 'ana12345');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(error(), minimum);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(session.calls, isNot(contains(startsWith('createAccount'))));

      await tester.enterText(field(signUpLoginField), 'anna');
      await tester.pumpAndSettle();
      expect(error(), isNull);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(session.calls, contains('createAccount anna Ana'));
    });

    testWidgets('a login the server would refuse says why and is not sent', (
      tester,
    ) async {
      await pumpTinodeChat(
        tester,
        session,
        features: const TinodeChatFeatures(signUpEmail: false),
      );
      await openSignUp(tester);
      final button = find.widgetWithText(FilledButton, strings.signUp);
      await tester.enterText(field(nameField), 'Ana');
      await tester.enterText(field(signUpLoginField), 'ana maria');
      await tester.enterText(field(signUpPasswordField), 'ana12345');
      await tester.enterText(field(signUpConfirmField), 'ana12345');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text(strings.loginCharacters), findsOneWidget);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);

      await tester.enterText(field(signUpLoginField), 'a' * 33);
      await tester.enterText(field(signUpConfirmField), 'ana12345');
      await tester.pumpAndSettle();
      expect(find.text(strings.maxLengthError(32)), findsOneWidget);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(session.calls, isNot(contains(startsWith('createAccount'))));

      await tester.enterText(field(signUpLoginField), 'ana.maria');
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(session.calls, contains('createAccount ana.maria Ana'));
    });

    testWidgets('a password under the minimum is not sent', (tester) async {
      await pumpTinodeChat(
        tester,
        session,
        features: const TinodeChatFeatures(
          signUpEmail: false,
          minPasswordLength: 12,
        ),
      );
      await openSignUp(tester);
      expect(find.text(strings.minLengthHelper(12)), findsOneWidget);

      final button = find.widgetWithText(FilledButton, strings.signUp);
      await tester.enterText(field(nameField), 'Carol');
      await tester.enterText(field(signUpLoginField), 'carol');
      await tester.enterText(field(signUpPasswordField), '12345678901');
      await tester.enterText(field(signUpConfirmField), '12345678901');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(session.calls, isNot(contains(startsWith('createAccount'))));

      await tester.enterText(field(signUpPasswordField), '123456789012');
      await tester.enterText(field(signUpConfirmField), '123456789012');
      await tester.pump();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(session.calls, contains('createAccount carol Carol'));
    });

    testWidgets('a taken login says so and stays', (tester) async {
      await pumpTinodeChat(tester, session);
      await openSignUp(tester);

      await tester.enterText(field(nameField), 'Alice');
      await tester.enterText(field(signUpLoginField), 'alice');
      await tester.enterText(field(signUpPasswordField), 'pw');
      await tester.enterText(field(signUpConfirmField), 'pw');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, strings.signUp));
      await tester.pumpAndSettle();

      expect(find.text(strings.loginTaken), findsOneWidget);
      expect(find.byType(SignUpForm), findsOneWidget);
    });

    testWidgets('the sign-in side of the switch goes back to signing in', (
      tester,
    ) async {
      await pumpTinodeChat(tester, session);
      await openSignUp(tester);

      await tester.tap(find.text(strings.loginTitle));
      await tester.pumpAndSettle();

      expect(find.byType(SignUpForm), findsNothing);
      expect(find.text(strings.loginHeadline), findsOneWidget);
      expect(field(nameField), findsNothing);
    });
  });

  group('email confirmation', () {
    setUp(() => session.requireEmails());

    testWidgets('asks for the email even where the host leaves it out', (
      tester,
    ) async {
      await pumpTinodeChat(
        tester,
        session,
        features: const TinodeChatFeatures(signUpEmail: false),
      );
      await tester.tap(find.text(strings.signUpTab));
      await tester.pumpAndSettle();

      expect(field('${strings.emailField} *'), findsOneWidget);
    });

    testWidgets('a sign-up needs the email, then its mailed code', (
      tester,
    ) async {
      await pumpTinodeChat(tester, session);
      await tester.tap(find.text(strings.signUpTab));
      await tester.pumpAndSettle();
      expect(field(strings.emailOptionalField), findsNothing);

      await tester.enterText(field(nameField), 'Carol');
      await tester.enterText(field(signUpLoginField), 'carol');
      await tester.enterText(field(signUpPasswordField), 'carol123');
      await tester.enterText(field(signUpConfirmField), 'carol123');
      await tester.pump();
      final button = find.widgetWithText(FilledButton, strings.signUp);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);

      await tester.enterText(
        field('${strings.emailField} *'),
        'carol@example.com',
      );
      await tester.pump();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(ConfirmEmailScreen), findsOneWidget);
      expect(backText(), findsNothing);

      await tester.enterText(field(strings.resetCodeField), '000000');
      await tester.pump();
      await tester.tap(find.text(strings.confirm));
      await tester.pumpAndSettle();
      expect(find.text(strings.wrongResetCode), findsOneWidget);

      await tester.enterText(field(strings.resetCodeField), '654321');
      await tester.tap(find.text(strings.confirm));
      await tester.pumpAndSettle();
      expect(find.text(strings.chatListTitle), findsOneWidget);
    });

    testWidgets('a login whose email waits for its code asks for it', (
      tester,
    ) async {
      session
        ..accounts['carol'] = 'carol123'
        ..emailCodes['carol'] = '654321';
      await pumpTinodeChat(tester, session);

      await tester.enterText(field(strings.loginField), 'carol');
      await tester.enterText(field(strings.passwordField), 'carol123');
      await tester.tap(find.widgetWithText(FilledButton, strings.signIn));
      await tester.pumpAndSettle();
      expect(find.byType(ConfirmEmailScreen), findsOneWidget);
      expect(backText(), findsNothing);

      await tester.enterText(field(strings.resetCodeField), '654321');
      await tester.pump();
      await tester.tap(find.text(strings.confirm));
      await tester.pumpAndSettle();
      expect(find.text(strings.chatListTitle), findsOneWidget);
    });
  });

  group('the links the login screen offers', () {
    Finder signUp() => find.text(strings.signUpTab);
    Finder reset() => find.text(strings.forgotPassword);

    testWidgets('by default sign-up, but no reset without email', (
      tester,
    ) async {
      await pumpTinodeChat(tester, session);
      expect(signUp(), findsOneWidget);
      expect(reset(), findsNothing);
    });

    testWidgets('by default a reset where the server requires email', (
      tester,
    ) async {
      session.requireEmails();
      await pumpTinodeChat(tester, session);
      expect(reset(), findsOneWidget);
    });

    testWidgets('as the host switches them', (tester) async {
      await pumpTinodeChat(
        tester,
        session,
        features: const TinodeChatFeatures(
          signUp: false,
          passwordReset: PasswordResetMode.always,
        ),
      );
      expect(signUp(), findsNothing);
      expect(reset(), findsOneWidget);
    });

    testWidgets('never hides the reset even where email is required', (
      tester,
    ) async {
      session.requireEmails();
      await pumpTinodeChat(
        tester,
        session,
        features: const TinodeChatFeatures(
          passwordReset: PasswordResetMode.never,
        ),
      );
      expect(reset(), findsNothing);
    });
  });

  testWidgets('back from a password reset names the login', (tester) async {
    session.requireEmails();
    await pumpTinodeChat(tester, session);
    await tester.tap(find.text(strings.forgotPassword));
    await tester.pumpAndSettle();
    expect(backText(), findsNothing);

    await tester.tap(backButton());
    await tester.pumpAndSettle();
    expect(find.byType(PasswordResetScreen), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('a reset code sets a new password, then the user signs in', (
    tester,
  ) async {
    session.requireEmails();
    await pumpTinodeChat(tester, session);
    await tester.tap(find.text(strings.forgotPassword));
    await tester.pumpAndSettle();
    expect(find.byType(PasswordResetScreen), findsOneWidget);

    await tester.enterText(field(strings.emailField), 'alice@example.com');
    await tester.tap(find.text(strings.sendResetCode));
    await tester.pumpAndSettle();
    expect(find.text(strings.resetCodeSent), findsOneWidget);

    await tester.enterText(field(strings.resetCodeField), '000000');
    await tester.enterText(field(strings.newPasswordField), 'new-pw');
    await tester.tap(find.text(strings.setPassword));
    await tester.pumpAndSettle();
    expect(find.text(strings.wrongResetCode), findsOneWidget);

    await tester.enterText(field(strings.resetCodeField), '123456');
    await tester.tap(find.text(strings.setPassword));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(strings.passwordResetDone), findsOneWidget);
    expect(session.passwords['alice'], 'new-pw');
  });

  testWidgets('signing in takes a password under the minimum', (tester) async {
    await pumpTinodeChat(
      tester,
      session,
      features: const TinodeChatFeatures(minPasswordLength: 12),
    );
    expect(find.text(strings.minLengthHelper(12)), findsNothing);

    await tester.enterText(field(strings.loginField), 'alice');
    await tester.enterText(field(strings.passwordField), 'alice123');
    await tester.tap(find.widgetWithText(FilledButton, strings.signIn));
    await tester.pumpAndSettle();
    expect(find.text(strings.chatListTitle), findsOneWidget);
  });

  group('the login screen', () {
    testWidgets("shows the host's header", (tester) async {
      await pumpTinodeChat(
        tester,
        session,
        loginHeader: const Text('Our logo'),
      );
      expect(find.text('Our logo'), findsOneWidget);
    });

    testWidgets('swaps its forms at once', (tester) async {
      await pumpTinodeChat(tester, session);

      await tester.tap(find.text(strings.signUpTab));
      await tester.pump();
      expect(find.byType(SignUpForm), findsOneWidget);
      expect(find.text(strings.signUpHeadline), findsOneWidget);

      await tester.tap(find.text(strings.loginTitle));
      await tester.pump();
      expect(find.byType(SignUpForm), findsNothing);
      expect(find.text(strings.loginHeadline), findsOneWidget);
    });

    testWidgets('with the keyboard open, the button stays above it, and the '
        'forms swap', (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpTinodeChat(
        tester,
        session,
        loginHeader: const SizedBox.square(dimension: 150),
      );
      Future<void> frames() async {
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await tester.tap(field(strings.loginField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await frames();
      const keyboardTop = 844 - 336;
      expect(
        tester
            .getRect(find.widgetWithText(FilledButton, strings.signIn))
            .bottom,
        lessThanOrEqualTo(keyboardTop),
      );

      await tester.tap(find.text(strings.signUpTab));
      await frames();
      expect(
        tester
            .getRect(find.widgetWithText(FilledButton, strings.signUp))
            .bottom,
        lessThanOrEqualTo(keyboardTop),
      );

      // The sign-up form shrinking back must not overflow.
      await tester.tap(find.text(strings.loginTitle));
      await frames();
      expect(tester.takeException(), isNull);
      expect(find.byType(SignUpForm), findsNothing);
    });
  });

  group('a login the host draws', () {
    Widget hostLogin(
      BuildContext context,
      TinodeLoginView login,
      Widget defaultLogin,
    ) {
      final signIn = login.mode == TinodeAuthMode.signIn;
      return ListView(
        children: [
          const Text('Our login'),
          if (login.signUpOffered)
            TextButton(
              onPressed: () => login.onModeChanged(
                signIn ? TinodeAuthMode.signUp : TinodeAuthMode.signIn,
              ),
              child: const Text('The other side'),
            ),
          login.form,
        ],
      );
    }

    testWidgets("replaces the default, in the screen's Scaffold", (
      tester,
    ) async {
      await pumpTinodeChat(tester, session, loginBuilder: hostLogin);
      expect(
        find.ancestor(
          of: find.text('Our login'),
          matching: find.byType(Scaffold),
        ),
        findsOneWidget,
      );
      expect(find.text(strings.loginHeadline), findsNothing);
    });

    testWidgets('logs in with the form', (tester) async {
      session.accounts['carol'] = 'carol123';
      await pumpTinodeChat(tester, session, loginBuilder: hostLogin);

      await tester.enterText(field(strings.loginField), 'carol');
      await tester.enterText(field(strings.passwordField), 'carol123');
      await tester.tap(find.widgetWithText(FilledButton, strings.signIn));
      await tester.pumpAndSettle();
      expect(find.text(strings.chatListTitle), findsOneWidget);
    });

    testWidgets('swaps the form with onModeChanged', (tester) async {
      await pumpTinodeChat(tester, session, loginBuilder: hostLogin);

      await tester.tap(find.text('The other side'));
      await tester.pump();
      expect(find.byType(SignUpForm), findsOneWidget);

      await tester.tap(find.text('The other side'));
      await tester.pump();
      expect(find.byType(SignUpForm), findsNothing);
    });

    testWidgets('still asks for the mailed code', (tester) async {
      session
        ..accounts['carol'] = 'carol123'
        ..emailCodes['carol'] = '654321';
      await pumpTinodeChat(tester, session, loginBuilder: hostLogin);

      await tester.enterText(field(strings.loginField), 'carol');
      await tester.enterText(field(strings.passwordField), 'carol123');
      await tester.tap(find.widgetWithText(FilledButton, strings.signIn));
      await tester.pumpAndSettle();
      expect(find.byType(ConfirmEmailScreen), findsOneWidget);
    });

    testWidgets('stays on signing in where sign-up is not offered', (
      tester,
    ) async {
      TinodeLoginView? seen;
      await pumpTinodeChat(
        tester,
        session,
        features: const TinodeChatFeatures(signUp: false),
        loginBuilder: (context, login, defaultLogin) {
          seen = login;
          return hostLogin(context, login, defaultLogin);
        },
      );
      expect(seen?.signUpOffered, isFalse);
      expect(seen?.mode, TinodeAuthMode.signIn);
      expect(find.text('The other side'), findsNothing);
    });

    testWidgets('can wrap the default', (tester) async {
      await pumpTinodeChat(
        tester,
        session,
        loginBuilder: (context, login, defaultLogin) => Stack(
          fit: StackFit.expand,
          children: [const Text('Behind it'), defaultLogin],
        ),
      );
      expect(find.text('Behind it'), findsOneWidget);
      expect(find.text(strings.loginHeadline), findsOneWidget);
    });
  });
}
