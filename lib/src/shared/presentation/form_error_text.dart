import 'package:flutter/material.dart';

/// [message] in the error colour, under a form; nothing without one.
class FormErrorText extends StatelessWidget {
  const FormErrorText({required this.message, super.key});

  final String? message;

  @override
  Widget build(BuildContext context) => switch (message) {
    null => const SizedBox.shrink(),
    final message => Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  };
}
