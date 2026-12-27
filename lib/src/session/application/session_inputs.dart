import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/session/data/client_tinode_session.dart';
import 'package:tinode_flutter_chat/src/session/data/network_monitor.dart';
import 'package:tinode_flutter_chat/src/session/data/tinode_session.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_chat_features.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_credentials.dart';

part 'session_inputs.g.dart';

/// The server to connect to; `createTinodeContainer` overrides it.
@Riverpod(keepAlive: true)
TinodeConfig tinodeConfig(Ref ref) =>
    throw UnimplementedError('Overridden by createTinodeContainer.');

/// The credentials the host passed to `TinodeChat`, if any.
@Riverpod(keepAlive: true)
TinodeCredentials? initialCredentials(Ref ref) => null;

/// Which account features the host offers; `createTinodeContainer`
/// overrides it.
@Riverpod(keepAlive: true)
TinodeChatFeatures tinodeChatFeatures(Ref ref) => const TinodeChatFeatures();

/// Whether the app is on screen when the chat starts; `createTinodeContainer`
/// overrides it. iOS also starts an app in the background, for a push.
@Riverpod(keepAlive: true)
bool startsOnScreen(Ref ref) => true;

/// How sessions are opened; tests override it with a fake.
@Riverpod(keepAlive: true)
SessionConnector sessionConnector(Ref ref) => ClientTinodeSession.connect;

/// How a remembered user's session starts without waiting for the server;
/// tests override it with a fake.
@Riverpod(keepAlive: true)
SessionRestorer sessionRestorer(Ref ref) => ClientTinodeSession.restore;

/// The OS's network reports; tests override it with a fake.
@Riverpod(keepAlive: true)
NetworkMonitor networkMonitor(Ref ref) => ConnectivityNetworkMonitor();
