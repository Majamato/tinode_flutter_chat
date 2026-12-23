import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/calls/data/webrtc_call_media.dart';

void main() {
  group('closing while something still opens', () {
    const channel = MethodChannel('FlutterWebRTC.Method');
    late List<String> methods;

    /// When set, the plugin answers this method only once it completes.
    late String held;
    late Completer<void> hold;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      methods = [];
      held = '';
      hold = Completer<void>();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            ..setMockMethodCallHandler(channel, (call) async {
              methods.add(call.method);
              if (call.method == held) {
                await hold.future;
              }
              return switch (call.method) {
                'createPeerConnection' => {'peerConnectionId': 'pc'},
                'getUserMedia' => {
                  'streamId': 'local',
                  'audioTracks': [
                    {
                      'id': 'mic',
                      'label': 'mic',
                      'kind': 'audio',
                      'enabled': true,
                    },
                  ],
                  'videoTracks': <Object?>[],
                },
                _ => null,
              };
            });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    });

    test('no link is created once the ICE servers arrive', () async {
      final servers = Completer<List<IceServer>>();
      final media = WebRtcCallMedia(servers.future);
      final offer = expectLater(media.createOffer(), throwsStateError);

      await media.close();
      servers.complete(const []);
      await offer;

      expect(methods, isNot(contains('createPeerConnection')));
    });

    test('a link created meanwhile is closed', () async {
      held = 'createPeerConnection';
      final media = WebRtcCallMedia(Future.value(const []));
      final offer = expectLater(media.createOffer(), throwsStateError);
      await pumpEventQueue();
      expect(methods, contains('createPeerConnection'));

      await media.close();
      hold.complete();
      await offer;

      expect(
        methods,
        containsAll(['peerConnectionClose', 'peerConnectionDispose']),
      );
      expect(methods, isNot(contains('createOffer')));
    });

    test('a microphone opened meanwhile is released', () async {
      held = 'getUserMedia';
      final media = WebRtcCallMedia(Future.value(const []));
      final open = expectLater(media.open(video: false), throwsStateError);
      await pumpEventQueue();

      await media.close();
      hold.complete();
      await open;

      expect(methods, containsAll(['trackDispose', 'streamDispose']));
    });
  });

  test('on iOS a call mixes with other apps, loud or not', () {
    const defaultToSpeaker = webrtc.AppleAudioCategoryOption.defaultToSpeaker;
    for (final loud in [true, false]) {
      final options = iosCallAudio(loud: loud).appleAudioCategoryOptions!;

      expect(options, contains(webrtc.AppleAudioCategoryOption.mixWithOthers));
      expect(options.contains(defaultToSpeaker), loud);
    }
  });

  test('passes the ICE servers on in the shape WebRTC takes', () {
    expect(
      iceConfiguration(const [
        IceServer(urls: ['stun:stun.example.com']),
        IceServer(
          urls: ['turn:turn.example.com', 'turns:turn.example.com:443'],
          username: 'u',
          credential: 'p',
          credentialType: 'password',
        ),
      ]),
      {
        'iceServers': [
          {
            'urls': ['stun:stun.example.com'],
          },
          {
            'urls': ['turn:turn.example.com', 'turns:turn.example.com:443'],
            'username': 'u',
            'credential': 'p',
            'credentialType': 'password',
          },
        ],
        'sdpSemantics': 'unified-plan',
      },
    );
  });
}
