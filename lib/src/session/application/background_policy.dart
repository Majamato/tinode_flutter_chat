import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/session/application/session_controller.dart';
import 'package:tinode_flutter_chat/src/session/data/tinode_session.dart';

part 'background_policy.g.dart';

/// How long the socket stays open after the app leaves the screen. Push
/// notifications cover the time after that, and the battery is spared.
const backgroundGrace = Duration(seconds: 15);

/// Whether the app is on screen. Suspends the session a while after it is
/// hidden and resumes it when it is shown again. During a call the session
/// stays open: a call that begins in the background, e.g. accepted on the
/// lock screen, resumes it, and the grace starts when the call ends.
///
/// An open session stays open while [holdOpen] works. A suspended one isn't
/// opened for a push (see `PushRelay`): that would show the user online.
@Riverpod(keepAlive: true)
class BackgroundPolicy extends _$BackgroundPolicy {
  Timer? _suspend;
  var _inCall = false;

  /// How many [holdOpen] run.
  var _working = 0;

  /// The grace ended meanwhile: the session is suspended once the last
  /// [holdOpen] ends.
  var _suspendAfterWork = false;

  /// Whether a call runs, as the call controller last said with
  /// [keepOpen].
  bool inCall() => _inCall;

  @override
  bool build() {
    ref.onDispose(() => _suspend?.cancel());
    return true;
  }

  void hidden() {
    state = false;
    _suspend?.cancel();
    _suspend = _inCall ? null : Timer(backgroundGrace, _suspendNow);
  }

  /// Resuming also probes a socket that stayed open but may have died.
  void shown() {
    state = true;
    _suspend?.cancel();
    _suspend = null;
    _suspendAfterWork = false;
    _session?.resume();
  }

  /// Whether a call is running, which keeps the session open.
  void keepOpen({required bool inCall}) {
    if (inCall == _inCall) {
      return;
    }
    _inCall = inCall;
    _suspend?.cancel();
    _suspend = !inCall && !state ? Timer(backgroundGrace, _suspendNow) : null;
    if (inCall) {
      _open();
    }
  }

  /// Opens a session suspended in the background for a moment, to hang up a
  /// call declined on the lock screen; the grace starts over.
  void wake() {
    _open();
    if (!state && !_inCall) {
      _suspend?.cancel();
      _suspend = Timer(backgroundGrace, _suspendNow);
    }
  }

  /// Runs [work], which needs the link, e.g. fetching what a push announced:
  /// a grace that ends meanwhile waits for it.
  Future<T> holdOpen<T>(Future<T> Function() work) async {
    _working++;
    try {
      return await work();
    } finally {
      _working--;
      if (_working == 0 && _suspendAfterWork) {
        _suspendAfterWork = false;
        _suspendNow();
      }
    }
  }

  void _open() {
    _suspendAfterWork = false;
    if (_session case final session? when session.status is Suspended) {
      session.resume();
    }
  }

  void _suspendNow() {
    if (_working > 0) {
      _suspendAfterWork = true;
    } else {
      _session?.suspend();
    }
  }

  TinodeSession? get _session =>
      ref.mounted ? ref.read(sessionControllerProvider).value?.session : null;
}
