import 'dart:async';
import 'dart:developer';

import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/calls/domain/call_media.dart';

/// How long a call waits for the host's ICE servers before it goes on with
/// the server's alone.
const hostIceServersTimeout = Duration(seconds: 3);

/// The ICE servers of one call: the [server]'s, then those the [host] gives
/// for this call, if it gives any.
///
/// Never fails. A host that fails, or takes longer than
/// [hostIceServersTimeout], leaves the call with the server's list: it may
/// still connect directly, or through the peer's relay.
Future<List<IceServer>> callIceServers(
  List<IceServer> server,
  HostIceServers? host,
) async {
  if (host == null) {
    return server;
  }
  try {
    return [...server, ...await host().timeout(hostIceServersTimeout)];
  } on Object catch (e, stackTrace) {
    log(
      "The call goes on without the host's ICE servers",
      name: 'tinode_flutter_chat',
      error: e,
      stackTrace: stackTrace,
    );
    return server;
  }
}
