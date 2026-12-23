import 'dart:developer';

import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/calls/domain/system_calls.dart';
import 'package:tinode_flutter_chat/src/session/data/tinode_session.dart';

/// How long telling the caller that the phone rings may take. Short: until
/// it is done, a push that stops the ringing may have to wait.
const backgroundRingingTimeout = Duration(seconds: 5);

/// Tells the caller that this phone rings for call [seq] in [topic], while
/// the app is in the background or closed. Best effort: failures are logged,
/// and the caller goes on hearing that the app tries to reach this phone.
Future<void> signalRingingFromBackground(
  SessionConnector connect,
  HangUpCredentials credentials,
  String topic,
  int seq,
) => sendCallEventFromBackground(
  connect,
  credentials,
  topic,
  seq,
  CallEvent.ringing,
  timeout: backgroundRingingTimeout,
);

/// Connects with [credentials], sends [event] for call [seq] in [topic] and
/// closes again. Only for the events a callee may send without attaching the
/// chat: ringing and hanging up. Failures are logged.
Future<void> sendCallEventFromBackground(
  SessionConnector connect,
  HangUpCredentials credentials,
  String topic,
  int seq,
  CallEvent event, {
  required Duration timeout,
}) async {
  TinodeSession? session;
  var isOver = false;
  try {
    await () async {
      final connected = await connect(
        TinodeConfig(
          server: credentials.server,
          apiKey: credentials.apiKey,
          userAgent: credentials.userAgent,
        ),
      );
      if (isOver) {
        // Too late: nobody else would close it.
        await connected.close();
        return;
      }
      session = connected;
      await connected.loginToken(credentials.token);
      connected.sendCallEvent(topic, seq, event);
    }().timeout(timeout);
  } on Object catch (e, stackTrace) {
    log(
      'Could not send ${event.name} for a call from the background',
      name: 'tinode_flutter_chat',
      error: e,
      stackTrace: stackTrace,
    );
  } finally {
    isOver = true;
    await session?.close();
  }
}
