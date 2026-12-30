import 'package:tinode_flutter_chat/src/chats/domain/message_sound.dart';

/// Silence, for platforms with no player.
final class NoMessageSound implements MessageSound {
  const NoMessageSound();

  @override
  void play() {}

  @override
  void dispose() {}
}
