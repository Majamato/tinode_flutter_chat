import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/calls/application/call_ice_servers.dart';

void main() {
  const server = [
    IceServer(urls: ['stun:stun.example.com']),
  ];
  const relay = IceServer(
    urls: ['turn:turn.example.com'],
    username: 'u',
    credential: 'p',
  );

  test("without a host's own, a call has the server's", () async {
    expect(await callIceServers(server, null), server);
  });

  test("the host's come after the server's", () async {
    expect(await callIceServers(server, () async => const [relay]), [
      ...server,
      relay,
    ]);
  });

  test("a host that fails leaves the server's", () async {
    expect(
      await callIceServers(server, () async => throw StateError('no network')),
      server,
    );
    expect(
      await callIceServers(server, () => throw StateError('at once')),
      server,
    );
  });

  test("a host that takes too long leaves the server's", () {
    fakeAsync((async) {
      final slow = Completer<List<IceServer>>();
      List<IceServer>? servers;
      unawaited(
        callIceServers(server, () => slow.future).then((s) => servers = s),
      );
      async.elapse(hostIceServersTimeout - const Duration(milliseconds: 1));
      expect(servers, isNull);

      async.elapse(const Duration(milliseconds: 1));
      expect(servers, server);

      // Its late failure reaches nobody.
      slow.completeError(StateError('late'));
      async.flushMicrotasks();
    });
  });
}
