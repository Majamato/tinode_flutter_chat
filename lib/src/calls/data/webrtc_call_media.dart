import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_media.dart';
import 'package:webrtc_interface/webrtc_interface.dart' show MediaStream;

/// The configuration of an `RTCPeerConnection` that uses [servers].
Map<String, Object?> iceConfiguration(List<IceServer> servers) => {
  'iceServers': [
    for (final server in servers)
      {
        'urls': server.urls,
        'username': ?server.username,
        'credential': ?server.credential,
        'credentialType': ?server.credentialType,
      },
  ],
  'sdpSemantics': 'unified-plan',
};

/// How a call shares the phone's audio on iOS, [loud] when it plays on the
/// loudspeaker unless there are headphones.
///
/// It mixes with other apps and makes them quieter. An app that starts to
/// play interrupts a call that doesn't mix, and iOS may never say that it's
/// done, so the call would stay silent. The plugin's own speaker functions
/// don't mix.
webrtc.AppleAudioConfiguration iosCallAudio({required bool loud}) =>
    webrtc.AppleAudioConfiguration(
      appleAudioCategory: webrtc.AppleAudioCategory.playAndRecord,
      appleAudioCategoryOptions: {
        webrtc.AppleAudioCategoryOption.mixWithOthers,
        webrtc.AppleAudioCategoryOption.duckOthers,
        webrtc.AppleAudioCategoryOption.allowBluetooth,
        webrtc.AppleAudioCategoryOption.allowBluetoothA2DP,
        webrtc.AppleAudioCategoryOption.allowAirPlay,
        if (loud) webrtc.AppleAudioCategoryOption.defaultToSpeaker,
      },
      appleAudioMode: webrtc.AppleAudioMode.voiceChat,
    );

/// [CallMedia] backed by the `flutter_webrtc` plugin.
final class WebRtcCallMedia implements CallMedia {
  WebRtcCallMedia(this._iceServers);

  final Future<List<IceServer>> _iceServers;
  final _candidates = StreamController<IceCandidate>.broadcast();
  final _remoteStreams = StreamController<MediaStream>.broadcast();
  final _linkStates = StreamController<CallLinkState>.broadcast();
  MediaStream? _local;
  webrtc.RTCPeerConnection? _connection;

  /// Set by [close]. What was still opening then is released as it arrives.
  var _closed = false;

  @override
  Stream<IceCandidate> get candidates => _candidates.stream;

  @override
  Stream<MediaStream> get remoteStreams => _remoteStreams.stream;

  @override
  Stream<CallLinkState> get linkStates => _linkStates.stream;

  @override
  Future<MediaStream> open({required bool video}) async {
    final MediaStream local;
    try {
      local = await webrtc.navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': video ? {'facingMode': 'user'} : false,
      });
    } on Object catch (e) {
      // The plugin reports a refusal only as text.
      throw CallMediaException(
        permissionDenied: '$e'.toLowerCase().contains('permission'),
        cause: e,
      );
    }
    if (_closed) {
      await _releaseLocal(local);
      throw StateError('The call ended while its media opened');
    }
    return _local = local;
  }

  @override
  Future<CallDescription> createOffer() async {
    final connection = await _connect();
    final offer = await connection.createOffer();
    await connection.setLocalDescription(offer);
    return _description(offer);
  }

  @override
  Future<CallDescription> answer(CallDescription offer) async {
    final connection = await _connect();
    await connection.setRemoteDescription(
      webrtc.RTCSessionDescription(offer.sdp, offer.type),
    );
    final answer = await connection.createAnswer();
    await connection.setLocalDescription(answer);
    return _description(answer);
  }

  @override
  Future<void> acceptAnswer(CallDescription answer) async =>
      _connection?.setRemoteDescription(
        webrtc.RTCSessionDescription(answer.sdp, answer.type),
      );

  @override
  Future<void> addCandidate(IceCandidate candidate) async =>
      _connection?.addCandidate(
        webrtc.RTCIceCandidate(
          candidate.candidate,
          candidate.sdpMid,
          candidate.sdpMLineIndex,
        ),
      );

  @override
  void setMicrophoneEnabled({required bool enabled}) {
    for (final track
        in _local?.getAudioTracks() ?? const <webrtc.MediaStreamTrack>[]) {
      track.enabled = enabled;
    }
  }

  @override
  void setCameraEnabled({required bool enabled}) {
    for (final track
        in _local?.getVideoTracks() ?? const <webrtc.MediaStreamTrack>[]) {
      track.enabled = enabled;
    }
  }

  @override
  Future<bool> switchCamera() async {
    if (_local?.getVideoTracks().firstOrNull case final track?) {
      return webrtc.Helper.switchCamera(track);
    }
    return true;
  }

  @override
  Future<void> setSpeakerOn({required bool on}) => Platform.isIOS
      ? _playOnIos(loud: on, overHeadphones: on)
      : webrtc.Helper.setSpeakerphoneOn(on);

  /// The plugin's name only says Bluetooth, but wired headphones count too.
  @override
  Future<void> useSpeakerUnlessHeadphones() => Platform.isIOS
      ? _playOnIos(loud: true, overHeadphones: false)
      : webrtc.Helper.setSpeakerphoneOnButPreferBluetooth();

  Future<void> _playOnIos({
    required bool loud,
    required bool overHeadphones,
  }) async {
    await webrtc.Helper.setAppleAudioConfiguration(iosCallAudio(loud: loud));
    // `Speaker` forces the loudspeaker; any other name stops forcing it.
    await webrtc.Helper.selectAudioOutput(
      overHeadphones ? 'Speaker' : 'default',
    );
  }

  @override
  Future<void> close() async {
    _closed = true;
    final local = _local;
    final connection = _connection;
    _local = null;
    _connection = null;
    if (local != null) {
      await _releaseLocal(local);
    }
    if (connection != null) {
      // The plugin still reports the closing link, and maybe a last path,
      // after the streams below are closed: nobody listens any more.
      connection
        ..onIceCandidate = null
        ..onTrack = null
        ..onConnectionState = null;
      await connection.close();
      await connection.dispose();
    }
    await _candidates.close();
    await _remoteStreams.close();
    await _linkStates.close();
  }

  static Future<void> _releaseLocal(MediaStream local) async {
    for (final track in local.getTracks()) {
      await track.stop();
    }
    await local.dispose();
  }

  /// Creates the peer connection, once the ICE servers are known, and adds
  /// the opened media to it.
  Future<webrtc.RTCPeerConnection> _connect() async {
    final servers = await _iceServers;
    if (_closed) {
      throw StateError('The call ended before its link was created');
    }
    final connection = await webrtc.createPeerConnection(
      iceConfiguration(servers),
    );
    if (_closed) {
      await connection.close();
      await connection.dispose();
      throw StateError('The call ended while its link was created');
    }
    // From here on, [close] closes it.
    _connection = connection;
    connection
      ..onIceCandidate = (candidate) {
        if (candidate.candidate case final line?
            when line.isNotEmpty && !_candidates.isClosed) {
          _candidates.add(
            IceCandidate(
              candidate: line,
              sdpMid: candidate.sdpMid,
              sdpMLineIndex: candidate.sdpMLineIndex,
            ),
          );
        }
      }
      ..onTrack = (event) {
        if (event.streams.firstOrNull case final stream?
            when !_remoteStreams.isClosed) {
          _remoteStreams.add(stream);
        }
      }
      ..onConnectionState = (state) {
        if (!_linkStates.isClosed) {
          _linkStates.add(_linkState(state));
        }
      };
    if (_local case final local?) {
      for (final track in local.getTracks()) {
        await connection.addTrack(track, local);
      }
    }
    return connection;
  }

  static CallDescription _description(webrtc.RTCSessionDescription d) =>
      CallDescription(type: d.type ?? '', sdp: d.sdp ?? '');

  static CallLinkState _linkState(webrtc.RTCPeerConnectionState state) =>
      switch (state) {
        webrtc.RTCPeerConnectionState.RTCPeerConnectionStateNew ||
        webrtc.RTCPeerConnectionState.RTCPeerConnectionStateConnecting =>
          CallLinkState.connecting,
        webrtc.RTCPeerConnectionState.RTCPeerConnectionStateConnected =>
          CallLinkState.connected,
        webrtc.RTCPeerConnectionState.RTCPeerConnectionStateDisconnected =>
          CallLinkState.disconnected,
        webrtc.RTCPeerConnectionState.RTCPeerConnectionStateFailed =>
          CallLinkState.failed,
        webrtc.RTCPeerConnectionState.RTCPeerConnectionStateClosed =>
          CallLinkState.closed,
      };
}
