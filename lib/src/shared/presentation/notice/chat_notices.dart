import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/icons/tinode_chat_icons.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/notice/chat_notice.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/notice/chat_notice_kind.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';

/// Tells the user, in a [ChatNotice] floating at the bottom of the screen,
/// what just happened. The only way the chat does: never a [SnackBar] of
/// one's own.
///
/// It shows through the app's [ScaffoldMessenger], which places it over the
/// tab bar, the composer or the keyboard, keeps it while pages open and
/// close, and announces it to screen readers. One shows at a time: a new
/// one replaces the last, as only the latest news matters. Does nothing in
/// an app without a messenger.
///
/// Get it before an `await`, and use it after: the page may be gone by then.
class ChatNotices {
  ChatNotices.of(BuildContext context)
    : _messenger = ScaffoldMessenger.maybeOf(context),
      _icons = TinodeChatIcons.of(context),
      _fadeOut = TinodeChatTheme.of(context).fadeDuration,
      _themes = InheritedTheme.capture(from: context, to: null);

  /// The snack bar shows only from .4 of it on.
  static const _entry = Duration(milliseconds: 500);

  final ScaffoldMessengerState? _messenger;
  final TinodeChatIcons _icons;
  final Duration _fadeOut;

  /// The chat's look, for a notice that shows in the host's own scaffold,
  /// above it.
  final CapturedThemes _themes;

  /// Says that what the user asked for is done.
  void success(String message) {
    unawaited(HapticFeedback.lightImpact());
    _show(ChatNoticeKind.success, _icons.picked, message);
  }

  /// Says what went wrong.
  void failure(String message) {
    unawaited(HapticFeedback.mediumImpact());
    _show(ChatNoticeKind.failure, _icons.problem, message);
  }

  void _show(ChatNoticeKind kind, IconData icon, String message) {
    _messenger
      // The waiting ones, then the one showing, at once: its exit would
      // hold the new one back.
      ?..clearSnackBars()
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: _themes.wrap(
            ChatNotice(kind: kind, icon: icon, message: message),
          ),
          duration: kind.duration,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: EdgeInsets.zero,
          backgroundColor: Colors.transparent,
          elevation: 0,
          showCloseIcon: false,
          // The capsule's shadow falls outside.
          clipBehavior: Clip.none,
        ),
        snackBarAnimationStyle: AnimationStyle(
          duration: _entry,
          reverseDuration: _fadeOut,
        ),
      );
  }
}
