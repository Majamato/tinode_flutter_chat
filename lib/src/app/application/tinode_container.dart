import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/attachments/application/attachment_inputs.dart';
import 'package:tinode_flutter_chat/src/attachments/data/attachment_picker.dart';
import 'package:tinode_flutter_chat/src/attachments/data/file_opener.dart';
import 'package:tinode_flutter_chat/src/attachments/data/file_store.dart';
import 'package:tinode_flutter_chat/src/attachments/data/gallery_saver.dart';
import 'package:tinode_flutter_chat/src/attachments/data/media_compressor.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/tinode_attachment_limits.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_inputs.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_media.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_tones.dart';
import 'package:tinode_flutter_chat/src/calls/domain/system_call_texts.dart';
import 'package:tinode_flutter_chat/src/calls/domain/system_calls.dart';
import 'package:tinode_flutter_chat/src/chats/application/message_sound_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/message_sound.dart';
import 'package:tinode_flutter_chat/src/offline/application/offline_inputs.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/src/offline/domain/tinode_cache_limits.dart';
import 'package:tinode_flutter_chat/src/push/application/push_inputs.dart';
import 'package:tinode_flutter_chat/src/push/data/port_names.dart';
import 'package:tinode_flutter_chat/src/session/application/session_inputs.dart';
import 'package:tinode_flutter_chat/src/session/data/network_monitor.dart';
import 'package:tinode_flutter_chat/src/session/data/tinode_session.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_chat_features.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_credentials.dart';
import 'package:tinode_flutter_chat/src/voice/application/voice_inputs.dart';
import 'package:tinode_flutter_chat/src/voice/domain/voice_player.dart';
import 'package:tinode_flutter_chat/src/voice/domain/voice_recorder.dart';
import 'package:tinode_flutter_chat/src/voice/domain/voice_speed_storage.dart';

/// The composition root: one container per `TinodeChat`, owned by it.
///
/// Automatic retry is off. Retrying a rejected login or a connect would
/// hide failures the user has to act on, and every retry here is explicit.
ProviderContainer createTinodeContainer({
  required TinodeConfig config,
  TinodeCredentials? credentials,
  TinodeChatFeatures features = const TinodeChatFeatures(),
  TinodeCacheLimits cacheLimits = const TinodeCacheLimits(),
  TinodeAttachmentLimits attachmentLimits = const TinodeAttachmentLimits(),
  SessionConnector? connector,
  SessionRestorer? restorer,
  ChatStoreOpener? storeOpener,
  FileStoreOpener? fileStoreOpener,
  FileOpener? fileOpener,
  AttachmentPicker? attachmentPicker,
  MediaCompressor? mediaCompressor,
  GallerySaver? gallerySaver,
  NetworkMonitor? network,
  HostIceServers? iceServers,
  CallMediaFactory? callMedia,
  SystemCalls? systemCalls,
  CallTones? callTones,
  SystemCallTexts? systemCallTexts,
  MessageSoundFactory? messageSound,
  VoiceRecorderFactory? voiceRecorder,
  VoicePlayerFactory? voicePlayer,
  VoiceSpeedStorage? voiceSpeedStorage,
  PortNames? portNames,
  bool? startsOnScreen,
}) => ProviderContainer(
  overrides: [
    tinodeConfigProvider.overrideWithValue(config),
    initialCredentialsProvider.overrideWithValue(credentials),
    tinodeChatFeaturesProvider.overrideWithValue(features),
    tinodeCacheLimitsProvider.overrideWithValue(cacheLimits),
    tinodeAttachmentLimitsProvider.overrideWithValue(attachmentLimits),
    ?_override(connector, sessionConnectorProvider.overrideWithValue),
    ?_override(restorer, sessionRestorerProvider.overrideWithValue),
    ?_override(storeOpener, chatStoreOpenerProvider.overrideWithValue),
    ?_override(fileStoreOpener, fileStoreOpenerProvider.overrideWithValue),
    ?_override(fileOpener, fileOpenerProvider.overrideWithValue),
    ?_override(attachmentPicker, attachmentPickerProvider.overrideWithValue),
    ?_override(mediaCompressor, mediaCompressorProvider.overrideWithValue),
    ?_override(gallerySaver, gallerySaverProvider.overrideWithValue),
    ?_override(network, networkMonitorProvider.overrideWithValue),
    ?_override(iceServers, hostIceServersProvider.overrideWithValue),
    ?_override(callMedia, callMediaFactoryProvider.overrideWithValue),
    ?_override(systemCalls, systemCallsProvider.overrideWithValue),
    ?_override(callTones, callTonesProvider.overrideWithValue),
    ?_override(systemCallTexts, systemCallTextsProvider.overrideWithValue),
    ?_override(messageSound, messageSoundFactoryProvider.overrideWithValue),
    ?_override(voiceRecorder, voiceRecorderFactoryProvider.overrideWithValue),
    ?_override(voicePlayer, voicePlayerFactoryProvider.overrideWithValue),
    ?_override(voiceSpeedStorage, voiceSpeedStorageProvider.overrideWithValue),
    ?_override(portNames, pushPortNamesProvider.overrideWithValue),
    ?_override(startsOnScreen, startsOnScreenProvider.overrideWithValue),
  ],
  retry: (_, _) => null,
);

/// Overrides a seam only when the caller supplied a [value] for it.
Override? _override<T extends Object>(
  T? value,
  Override Function(T value) override,
) => value == null ? null : override(value);
