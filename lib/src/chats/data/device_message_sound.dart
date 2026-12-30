import 'dart:io';

import 'package:tinode_flutter_chat/src/chats/data/just_audio_message_sound.dart';
import 'package:tinode_flutter_chat/src/chats/data/no_message_sound.dart';
import 'package:tinode_flutter_chat/src/chats/data/system_message_sound.dart';
import 'package:tinode_flutter_chat/src/chats/domain/message_sound.dart';

/// How this device plays the sound of a message; [loadAsset] reads its file.
MessageSound deviceMessageSound(AssetLoader loadAsset) {
  if (Platform.isIOS) {
    return SystemMessageSound(loadAsset);
  }
  if (Platform.isAndroid || Platform.isMacOS) {
    return JustAudioMessageSound();
  }
  return const NoMessageSound();
}
