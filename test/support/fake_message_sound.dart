import 'package:tinode_flutter_chat/src/chats/domain/message_sound.dart';

/// A [MessageSound] that counts how often it [played].
final class FakeMessageSound implements MessageSound {
  int played = 0;
  bool disposed = false;

  @override
  void play() => played++;

  @override
  void dispose() => disposed = true;
}
