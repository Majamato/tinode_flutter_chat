import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/tinode_chat_icons.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// A password field with an eye that shows or hides what was typed, and
/// an optional [PasswordField.helperText] under it, replaced by the
/// [PasswordField.errorText], if any.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.label,
    required this.autofillHints,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
    this.focusNode,
    this.helperText,
    this.errorText,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final Iterable<String> autofillHints;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;

  /// Under the field, when set.
  final String? helperText;

  /// Under the field, in the error colour, when set.
  final String? errorText;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  var _hidden = true;

  @override
  Widget build(BuildContext context) {
    final icons = TinodeChatIcons.of(context);
    final strings = TinodeChatStrings.of(context);
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helperText,
        helperMaxLines: 2,
        errorText: widget.errorText,
        errorMaxLines: 2,
        suffixIcon: IconButton(
          tooltip: _hidden ? strings.showPassword : strings.hidePassword,
          isSelected: !_hidden,
          icon: Icon(icons.showPassword),
          selectedIcon: Icon(icons.hidePassword),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
      autofillHints: widget.autofillHints,
      obscureText: _hidden,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
    );
  }
}
