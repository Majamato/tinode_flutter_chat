import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/session/application/background_policy.dart';
import 'package:tinode_flutter_chat/src/session/application/credentials_controller.dart';
import 'package:tinode_flutter_chat/src/session/application/session_controller.dart';
import 'package:tinode_flutter_chat/src/session/application/session_inputs.dart';

part 'network_policy.g.dart';

/// How long network reports must stay quiet before acting on them: iOS
/// can report `none` and then `wifi` within moments.
const networkSettle = Duration(seconds: 1);

/// The probe deadline after a network change, which makes a dead socket
/// likely; the idle probe keeps the client's longer default.
const networkProbeTimeout = Duration(seconds: 4);

/// The probe deadline after a network change during a call. A dropped
/// socket ends the call (the server ties calls to the session), so a slow
/// but alive mobile link gets the client's normal deadline.
const networkProbeTimeoutInCall = Duration(seconds: 10);

/// Turns the OS's network changes into checks of the link. Only a hint:
/// the socket's own status decides what the user sees. While nobody is
/// logged in, a network that comes back also retries a connection that
/// failed: the login screen has no button for it, and learns from the server
/// what to offer.
@Riverpod(keepAlive: true)
class NetworkPolicy extends _$NetworkPolicy {
  @override
  void build() {
    Timer? settle;
    final changes = ref.watch(networkMonitorProvider).changes.listen(
      (available) {
        settle?.cancel();
        settle = Timer(networkSettle, () => _check(available: available));
      },
      // A broken hint source must never break the chat.
      onError: (Object _) {},
    );
    ref.onDispose(() {
      settle?.cancel();
      unawaited(changes.cancel());
    });
  }

  void _check({required bool available}) {
    final state = ref.read(sessionControllerProvider);
    if (state.hasError && !state.isLoading) {
      if (available &&
          ref.read(credentialsControllerProvider) == null &&
          ref.read(backgroundPolicyProvider)) {
        ref.read(sessionControllerProvider.notifier).reconnect();
      }
      return;
    }
    final session = state.value?.session;
    if (session == null) {
      return;
    }
    switch (session.status) {
      case Connected():
        session.resume(
          probeTimeout: ref.read(backgroundPolicyProvider.notifier).inCall()
              ? networkProbeTimeoutInCall
              : networkProbeTimeout,
        );
      case Reconnecting() when available:
        session.resume();
      case _:
      // Suspended in the background or closed for good: not ours to wake.
    }
  }
}
