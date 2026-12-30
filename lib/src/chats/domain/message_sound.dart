/// Creates the [MessageSound] of one `TinodeChat`.
typedef MessageSoundFactory = MessageSound Function();

/// The sound of a message arriving in the open chat. The chat logic drives
/// it through this interface, so it runs in tests without a device.
abstract interface class MessageSound {
  /// Plays it once, over whatever else plays. A failure leaves the message
  /// silent, and never reaches the caller of this.
  void play();

  void dispose();
}
