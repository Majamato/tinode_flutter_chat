import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/session/application/session_inputs.dart';
import 'package:tinode_flutter_chat/src/session/application/sign_up_controller.dart';
import 'package:tinode_flutter_chat/src/session/domain/login_problem.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_chat_features.dart';
import 'package:tinode_flutter_chat/src/session/presentation/confirm_email_screen.dart';
import 'package:tinode_flutter_chat/src/session/presentation/password_field.dart';
import 'package:tinode_flutter_chat/src/session/presentation/sign_up_button.dart';
import 'package:tinode_flutter_chat/src/session/presentation/sign_up_error_text.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// Name, login and password fields, the password typed twice, all marked
/// required, then the email where the server needs one or the host lets
/// users give one. The login sits right above the password, as on sign-in,
/// and says it must be unique. The button sends them once the required
/// ones are filled, both passwords match, the login is one the server takes
/// ([LoginProblem]) and the password has the host's shortest length, if
/// any. A login or password that won't do says why in red once the user
/// leaves its field. The repeated password never leaves the form. When the
/// server mails a code to confirm the email, it opens the screen that
/// takes it, over the login screen. Under the button, the host's terms, if
/// any. Watches whether there is an email field and whether the server
/// needs it; the button and error text below watch the submission.
class SignUpForm extends ConsumerStatefulWidget {
  const SignUpForm({super.key});

  @override
  ConsumerState<SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends ConsumerState<SignUpForm> {
  final _name = TextEditingController();
  final _login = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _loginFocus = FocusNode();
  final _passwordFocus = FocusNode();
  late final _passwords = Listenable.merge([_password, _confirm]);
  late final _filled = Listenable.merge([_name, _login, _email, _passwords]);

  @override
  void dispose() {
    _name.dispose();
    _login.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _loginFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  static String _required(String label) => '$label *';

  TinodeChatFeatures get _features => ref.read(tinodeChatFeaturesProvider);

  LoginProblem? get _loginProblem => LoginProblem.of(
    _login.text.trim(),
    hostMinLength: _features.minLoginLength,
  );

  bool get _passwordAllowed => _features.allowsNewPassword(_password.text);

  bool _complete({required bool needsEmail}) =>
      _name.text.trim().isNotEmpty &&
      _loginProblem == null &&
      _password.text.isNotEmpty &&
      _password.text == _confirm.text &&
      _passwordAllowed &&
      (!needsEmail || _email.text.trim().isNotEmpty);

  /// Why the login won't do, once the user has left its field.
  String? _loginError(TinodeChatStrings strings) {
    if (_loginFocus.hasFocus || _login.text.trim().isEmpty) {
      return null;
    }
    return switch (_loginProblem) {
      LoginProblem.characters => strings.loginCharacters,
      LoginProblem.tooShort => strings.minLengthHelper(
        LoginProblem.minLengthOf(_features.minLoginLength),
      ),
      LoginProblem.tooLong => strings.maxLengthError(LoginProblem.maxLength),
      null => null,
    };
  }

  void _submit([String? _]) => unawaited(_onSubmit());

  Future<void> _onSubmit() async {
    if (!_complete(needsEmail: ref.read(signUpNeedsEmailProvider))) {
      return;
    }
    final navigator = Navigator.of(context);
    final (login, password) = (_login.text.trim(), _password.text);
    final confirm = await ref
        .read(signUpControllerProvider.notifier)
        .submit(
          login: login,
          password: password,
          name: _name.text,
          email: _email.text,
        );
    if (confirm) {
      unawaited(
        navigator.push(
          ConfirmEmailScreen.route(login: login, password: password),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = TinodeChatStrings.of(context);
    final needsEmail = ref.watch(signUpNeedsEmailProvider);
    final asksEmail = ref.watch(signUpAsksEmailProvider);
    final features = ref.watch(tinodeChatFeaturesProvider);
    final loginLength = switch (features.minLoginLength) {
      final min? => strings.minLengthHelper(min),
      null => null,
    };
    final passwordLength = switch (features.minPasswordLength) {
      final min? => strings.minLengthHelper(min),
      null => null,
    };
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: _required(strings.displayNameField),
            ),
            autofillHints: const [AutofillHints.name],
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: Listenable.merge([_login, _loginFocus]),
            builder: (_, _) => TextField(
              controller: _login,
              focusNode: _loginFocus,
              decoration: InputDecoration(
                labelText: _required(strings.signUpLoginField),
                helperText: loginLength == null
                    ? strings.signUpLoginHelper
                    : '$loginLength. ${strings.signUpLoginHelper}',
                helperMaxLines: 3,
                errorText: _loginError(strings),
                errorMaxLines: 4,
              ),
              autofillHints: const [AutofillHints.newUsername],
              autocorrect: false,
              textInputAction: TextInputAction.next,
            ),
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: Listenable.merge([_password, _passwordFocus]),
            builder: (_, _) => PasswordField(
              controller: _password,
              focusNode: _passwordFocus,
              label: _required(strings.passwordField),
              helperText: passwordLength,
              errorText:
                  !_passwordFocus.hasFocus &&
                      _password.text.isNotEmpty &&
                      !_passwordAllowed
                  ? passwordLength
                  : null,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.next,
            ),
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: _passwords,
            builder: (_, _) => PasswordField(
              controller: _confirm,
              label: _required(strings.confirmPasswordField),
              autofillHints: const [AutofillHints.newPassword],
              errorText:
                  _confirm.text.isNotEmpty && _confirm.text != _password.text
                  ? strings.passwordsDontMatch
                  : null,
              textInputAction: asksEmail
                  ? TextInputAction.next
                  : TextInputAction.done,
              onSubmitted: asksEmail ? null : _submit,
            ),
          ),
          if (asksEmail) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _email,
              decoration: InputDecoration(
                labelText: needsEmail
                    ? _required(strings.emailField)
                    : strings.emailOptionalField,
              ),
              autofillHints: const [AutofillHints.email],
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onSubmitted: _submit,
            ),
          ],
          const SizedBox(height: 8),
          const SignUpErrorText(),
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: _filled,
            builder: (_, _) => SignUpButton(
              onSubmit: _complete(needsEmail: needsEmail) ? _submit : null,
            ),
          ),
          if (strings.signUpTerms.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              strings.signUpTerms,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
