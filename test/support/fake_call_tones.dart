import 'package:tinode_flutter_chat/src/calls/domain/call_tones.dart';

/// [CallTones] that record in [log] what the caller hears, one entry for
/// each change; null is silence.
final class FakeCallTones implements CallTones {
  final log = <CallTone?>[];

  CallTone? get playing => log.lastOrNull;

  @override
  void play(CallTone? tone) {
    if (tone != playing) {
      log.add(tone);
    }
  }
}
