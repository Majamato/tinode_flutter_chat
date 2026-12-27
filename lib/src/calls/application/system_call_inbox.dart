import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_inputs.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_push_handler.dart';
import 'package:tinode_flutter_chat/src/calls/domain/system_calls.dart';
import 'package:tinode_flutter_chat/src/session/application/background_policy.dart';

part 'system_call_inbox.g.dart';

/// What happens on the phone's own call screens, for the session that can act
/// on it. While there is none, e.g. as a call push just started the app, it
/// keeps the actions and wakes the connection.
@Riverpod(keepAlive: true)
SystemCallInbox systemCallInbox(Ref ref) {
  final background = ref.watch(backgroundPolicyProvider.notifier);
  final inbox = SystemCallInbox(
    ref.watch(systemCallsProvider).actions,
    background.wake,
  );
  ref.onDispose(inbox.close);
  return inbox;
}

/// Hands each of [_actions] to whoever took the inbox last ([take]), in
/// order. Those that come while nobody has it wait, as long as a call rings.
final class SystemCallInbox {
  SystemCallInbox(this._actions, this._onKept) {
    _subscription = _actions.listen(_add);
  }

  final Stream<SystemCallAction> _actions;

  /// Called when an action comes that nobody takes.
  final void Function() _onKept;
  late final StreamSubscription<SystemCallAction> _subscription;
  final _kept = <({SystemCallAction action, DateTime at})>[];
  void Function(SystemCallAction action)? _taker;

  /// Gives [taker] the actions from now on, after those kept. Returns how to
  /// give the inbox back.
  void Function() take(void Function(SystemCallAction action) taker) {
    _taker = taker;
    // After the caller is done setting itself up.
    scheduleMicrotask(() => _handOver(taker));
    return () {
      if (identical(_taker, taker)) {
        _taker = null;
      }
    };
  }

  void close() {
    _taker = null;
    _kept.clear();
    unawaited(_subscription.cancel());
  }

  void _add(SystemCallAction action) {
    final taker = _taker;
    if (taker != null && _kept.isEmpty) {
      taker(action);
      return;
    }
    _kept.add((action: action, at: clock.now()));
    if (taker == null) {
      _onKept();
    }
  }

  void _handOver(void Function(SystemCallAction action) taker) {
    while (_kept.isNotEmpty && identical(_taker, taker)) {
      final (:action, :at) = _kept.removeAt(0);
      if (clock.now().difference(at) < callPushLifetime) {
        taker(action);
      }
    }
  }
}
