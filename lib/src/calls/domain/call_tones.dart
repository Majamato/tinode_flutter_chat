import 'package:tinode_flutter_chat/src/calls/domain/active_call.dart';

/// What the caller hears until the call is answered.
enum CallTone {
  /// The app is trying to reach the other phone.
  trying,

  /// The other phone rings.
  ringing;

  /// The sound that goes with [call]; null for silence.
  static CallTone? of(ActiveCall? call) => switch (call) {
    ActiveCall(direction: CallDirection.outgoing, stage: CallStage.calling) =>
      trying,
    ActiveCall(direction: CallDirection.outgoing, stage: CallStage.ringing) =>
      ringing,
    _ => null,
  };
}

/// Plays the caller's sounds. The call logic drives it through this
/// interface, so it runs in tests without a device.
// An interface like the other seams, so that a test can hold a fake.
// ignore: one_member_abstracts
abstract interface class CallTones {
  /// Plays [tone] over and over, in place of the one that plays; null stops
  /// it. The tone that already plays goes on. A failure leaves the call
  /// silent, and never reaches the caller of this.
  void play(CallTone? tone);
}
