import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/app/application/tinode_container.dart';
import 'package:tinode_flutter_chat/src/attachments/data/attachment_picker.dart';
import 'package:tinode_flutter_chat/src/attachments/data/file_opener.dart';
import 'package:tinode_flutter_chat/src/attachments/data/media_compressor.dart';
import 'package:tinode_flutter_chat/src/attachments/data/memory_file_store.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_media.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_tones.dart';
import 'package:tinode_flutter_chat/src/calls/domain/system_calls.dart';
import 'package:tinode_flutter_chat/src/chats/domain/message_sound.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/src/push/data/port_names.dart';
import 'package:tinode_flutter_chat/src/session/application/session_controller.dart';
import 'package:tinode_flutter_chat/src/session/data/tinode_session.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_chat_features.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_credentials.dart';
import 'package:tinode_flutter_chat/src/voice/domain/voice_player.dart';
import 'package:tinode_flutter_chat/src/voice/domain/voice_recorder.dart';
import 'package:tinode_flutter_chat/src/voice/domain/voice_speed_storage.dart';

import 'fake_attachment_picker.dart';
import 'fake_call_media.dart';
import 'fake_call_tones.dart';
import 'fake_media_compressor.dart';
import 'fake_message_sound.dart';
import 'fake_network_monitor.dart';
import 'fake_system_calls.dart';
import 'fake_tinode_session.dart';
import 'fake_voice_player.dart';
import 'fake_voice_recorder.dart';
import 'memory_voice_speed_storage.dart';

final testConfig = TinodeConfig(
  server: Uri.parse('ws://localhost:6060'),
  apiKey: 'test-key',
  userAgent: 'tinode_flutter_chat-test/0.1',
);

/// The package's container, wired to [connector], disposed after the test.
/// A remembered user's session comes from [restorer], by default the
/// session [connector] hands out, restored. Caches live in [storeOpener],
/// by default a fresh one in memory, and files in [fileStoreOpener], also
/// in memory. Opened files go to [fileOpener], by default one that opens
/// nothing. Calls get fake media unless [callMedia] says otherwise, and
/// fake system call screens and sounds unless [systemCalls] and [callTones]
/// do. A message that arrives makes no sound; [messageSound] can count
/// them. Voice messages
/// record and play with fakes unless [voiceRecorder] and [voicePlayer]
/// say otherwise, at a speed kept in memory unless [voiceSpeedStorage] is
/// given.
ProviderContainer createTestContainer({
  required SessionConnector connector,
  SessionRestorer? restorer,
  ChatStoreOpener? storeOpener,
  MemoryFileStoreOpener? fileStoreOpener,
  FileOpener? fileOpener,
  AttachmentPicker? attachmentPicker,
  MediaCompressor? mediaCompressor,
  TinodeCredentials? credentials,
  HostIceServers? iceServers,
  CallMediaFactory? callMedia,
  SystemCalls? systemCalls,
  CallTones? callTones,
  MessageSoundFactory? messageSound,
  VoiceRecorderFactory? voiceRecorder,
  VoicePlayerFactory? voicePlayer,
  VoiceSpeedStorage? voiceSpeedStorage,
  TinodeChatFeatures features = const TinodeChatFeatures(),
  PortNames? portNames,
  bool? startsOnScreen,
}) {
  final container = createTinodeContainer(
    config: testConfig,
    features: features,
    credentials: credentials,
    connector: connector,
    restorer:
        restorer ??
        (config, token) async =>
            (await connector(config) as FakeTinodeSession)..restoreWith(token),
    storeOpener: storeOpener ?? MemoryChatStoreOpener(),
    fileStoreOpener: fileStoreOpener ?? MemoryFileStoreOpener(),
    fileOpener: fileOpener ?? (_, {mimeType}) async => false,
    attachmentPicker: attachmentPicker ?? FakeAttachmentPicker(),
    mediaCompressor: mediaCompressor ?? FakeMediaCompressor(),
    gallerySaver: (_, {required isVideo}) async {},
    network: FakeNetworkMonitor(),
    iceServers: iceServers,
    callMedia: callMedia ?? FakeCallMedia.new,
    systemCalls: systemCalls ?? FakeSystemCalls(),
    callTones: callTones ?? FakeCallTones(),
    messageSound: messageSound ?? FakeMessageSound.new,
    voiceRecorder: voiceRecorder ?? FakeVoiceRecorder.new,
    voicePlayer: voicePlayer ?? FakeVoicePlayer.new,
    voiceSpeedStorage: voiceSpeedStorage ?? MemoryVoiceSpeedStorage(),
    portNames: portNames,
    startsOnScreen: startsOnScreen,
  );
  addTearDown(container.dispose);
  return container;
}

/// Lets streams, microtasks and pending futures settle.
Future<void> settle() => Future<void>.delayed(Duration.zero);

/// A container whose session is already logged in to [session].
Future<ProviderContainer> loggedInContainer(
  FakeTinodeSession session, {
  HostIceServers? iceServers,
  CallMediaFactory? callMedia,
  SystemCalls? systemCalls,
  CallTones? callTones,
  MessageSoundFactory? messageSound,
  MemoryFileStoreOpener? fileStoreOpener,
  FileOpener? fileOpener,
  AttachmentPicker? attachmentPicker,
  VoiceRecorderFactory? voiceRecorder,
  VoicePlayerFactory? voicePlayer,
  VoiceSpeedStorage? voiceSpeedStorage,
  TinodeChatFeatures features = const TinodeChatFeatures(),
  ChatStoreOpener? storeOpener,
  PortNames? portNames,
}) async {
  final container = createTestContainer(
    connector: connectTo(session),
    credentials: TinodeCredentials.token(session.token),
    iceServers: iceServers,
    callMedia: callMedia,
    systemCalls: systemCalls,
    callTones: callTones,
    messageSound: messageSound,
    fileStoreOpener: fileStoreOpener,
    fileOpener: fileOpener,
    attachmentPicker: attachmentPicker,
    voiceRecorder: voiceRecorder,
    voicePlayer: voicePlayer,
    voiceSpeedStorage: voiceSpeedStorage,
    features: features,
    storeOpener: storeOpener,
    portNames: portNames,
  )..listen(sessionControllerProvider, (_, _) {});
  await container.read(sessionControllerProvider.future);
  return container;
}
