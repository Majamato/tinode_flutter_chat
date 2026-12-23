import 'dart:async';

import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_media.dart';
import 'package:tinode_flutter_chat/src/session/data/tinode_session.dart';
import 'package:webrtc_interface/webrtc_interface.dart' show MediaStream;

/// What one call holds while it runs: the attach of its topic, its
/// [CallMedia] and their events, the peer's early network paths, the
/// setup timer and the reconnect timer.
///
/// [release] lets go of all of it at once. Work started for the call
/// checks [isReleased] after every `await` and stops once it is set.
final class CallResources {
  CallResources(this._session);

  final TinodeSession _session;
  var _released = false;
  final _whenReleased = Completer<void>();

  Future<bool>? _attached;
  String? _topic;

  CallMedia? _media;
  var _subscriptions = <StreamSubscription<Object?>>[];

  /// The peer's network paths that arrived before its description.
  final _earlyCandidates = <IceCandidate>[];
  var _hasPeerDescription = false;

  Timer? _setupTimer;
  Timer? _reconnectTimer;

  /// True once the call is over; nothing here is held any more.
  bool get isReleased => _released;

  /// Completes when the call is over.
  Future<void> get whenReleased => _whenReleased.future;

  /// The server must say whether the call still waits before it goes on: it
  /// was accepted on the system's screen before this session held it, or the
  /// link dropped while it rang. A session that is still connecting doesn't
  /// end it.
  bool awaitingServer = false;

  /// The call may play the caller's sounds: the system gave it the phone's
  /// audio.
  bool mayPlayTones = false;

  /// Null until [useMedia], and again after [release].
  CallMedia? get media => _media;

  /// Completes with whether the call's topic got attached.
  Future<bool> get attached => _attached ?? Future.value(false);

  /// Attaches [topic] for the call. Completes with false, and detaches
  /// again, if the call was released meanwhile.
  Future<bool> attach(String topic) => _attached = _attach(topic);

  /// [attached], after attaching [topic] again if that failed, e.g. as the
  /// link dropped. Callers that overlap share one attach: [release] gives
  /// back only one.
  Future<bool> ensureAttached(String topic) async {
    while (_attached != null) {
      final current = _attached;
      try {
        return await current!;
      } on Object {
        if (identical(current, _attached)) {
          break;
        }
      }
    }
    return attach(topic);
  }

  /// Takes over [topic], which an invite check attached already.
  void adopt(String topic) {
    _topic = topic;
    _attached = Future.value(true);
  }

  Future<bool> _attach(String topic) async {
    await _session.attach(topic);
    if (_released) {
      unawaited(_detach(topic));
      return false;
    }
    _topic = topic;
    return true;
  }

  /// Makes [media] the call's and passes its events on until [release].
  void useMedia(
    CallMedia media, {
    required void Function(IceCandidate candidate) onCandidate,
    required void Function(MediaStream stream) onRemoteStream,
    required void Function(CallLinkState link) onLink,
  }) {
    _media = media;
    _subscriptions = [
      media.candidates.listen(onCandidate),
      media.remoteStreams.listen(onRemoteStream),
      media.linkStates.listen(onLink),
    ];
  }

  /// Passes a network path the peer found to the media. Paths that arrive
  /// before the peer's description wait for [peerDescriptionSet].
  Future<void> addPeerCandidate(IceCandidate candidate) async {
    if (!_hasPeerDescription) {
      _earlyCandidates.add(candidate);
      return;
    }
    try {
      await _media?.addCandidate(candidate);
    } on Object {
      // One unusable path is no reason to end the call; others may work.
    }
  }

  /// The media took the peer's description: the paths that waited go in.
  Future<void> peerDescriptionSet() async {
    _hasPeerDescription = true;
    final early = List.of(_earlyCandidates);
    _earlyCandidates.clear();
    for (final candidate in early) {
      await addPeerCandidate(candidate);
    }
  }

  /// Calls [onTimeout] after [timeout], unless [stopSetupTimer] or
  /// [release] comes first.
  void startSetupTimer(Duration timeout, void Function() onTimeout) {
    _setupTimer?.cancel();
    _setupTimer = Timer(timeout, onTimeout);
  }

  void stopSetupTimer() => _setupTimer?.cancel();

  /// For a link that is down, or failed before it connected: calls
  /// [onTimeout] after [timeout], unless [stopReconnectTimer] or
  /// [release] comes first. A timer that already runs keeps its deadline.
  void startReconnectTimer(Duration timeout, void Function() onTimeout) {
    if (!(_reconnectTimer?.isActive ?? false)) {
      _reconnectTimer = Timer(timeout, onTimeout);
    }
  }

  void stopReconnectTimer() => _reconnectTimer?.cancel();

  /// Ends the call's hold on everything: the timer, the media and their
  /// events, and the topic.
  void release() {
    if (_released) {
      return;
    }
    _released = true;
    _whenReleased.complete();
    _setupTimer?.cancel();
    _reconnectTimer?.cancel();
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    _subscriptions = [];
    _earlyCandidates.clear();
    if (_media case final media?) {
      _media = null;
      unawaited(media.close().then((_) {}, onError: (_) {}));
    }
    if (_topic case final topic?) {
      _topic = null;
      unawaited(_detach(topic));
    }
  }

  Future<void> _detach(String topic) =>
      _session.detach(topic).then((_) {}, onError: (_) {});
}
