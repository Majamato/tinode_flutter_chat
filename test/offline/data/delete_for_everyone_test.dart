import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/offline/data/cached_tinode_session.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_database.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outbox_event.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

/// Deletions queued offline, on a server that deletes messages for everyone
/// only until they are ten minutes old. Message 2 is sent at minute 2.
void main() {
  late FakeTinodeSession remote;
  late CachedTinodeSession session;
  late List<TopicDeletion> deletions;
  late DateTime now;

  setUp(() async {
    now = at(3);
    remote = FakeTinodeSession(
      serverInfo: const ServerInfo(version: '0.25', raw: {'msgDelAge': 600}),
      chats: [chat(bob, name: 'Bob', lastSeq: 2, lastMessageAt: at(2))],
      histories: {
        bob: [message(bob, 1), message(bob, 2, from: alice)],
      },
    );
    // Its listeners keep the clock of the zone it starts in.
    session = withClock(
      Clock(() => now),
      () => CachedTinodeSession(
        remote,
        ChatStore(ChatDatabase(NativeDatabase.memory())),
        userId: alice,
      ),
    );
    addTearDown(session.close);
    deletions = [];
    session.deletions.listen(deletions.add);
    await session.attach(bob);
    await session.history(bob, limit: 32);
  });

  /// Deletes message 2 offline, and comes back online at [minute].
  Future<void> deleteAndReconnect({
    required int minute,
    bool forEveryone = true,
  }) async {
    remote.emitStatus(
      const Reconnecting(attempt: 1, retryIn: Duration(seconds: 1)),
    );
    await session.delete(bob, [
      const SeqRange.single(2),
    ], forEveryone: forEveryone);
    now = at(minute);
    remote.emitStatus(const Connected());
    await settle();
    await settle();
  }

  Iterable<String> sent() => remote.calls.where((c) => c.startsWith('delete'));

  Future<List<int>> shown() async => [
    for (final m in await session.history(bob, limit: 32)) m.seq,
  ];

  test('in time, it goes out', () async {
    await deleteAndReconnect(minute: 5);
    expect(sent(), ['delete $bob 2-3 hard']);
    expect(await shown(), [1]);
  });

  test('too late, the message comes back and nothing is asked', () async {
    await deleteAndReconnect(minute: 30);
    expect(sent(), isEmpty);
    expect(deletions.last.restored, isTrue);
    expect(await shown(), [1, 2]);
  });

  test('for the user alone there is no limit', () async {
    await deleteAndReconnect(minute: 30, forEveryone: false);
    expect(sent(), ['delete $bob 2-3']);
    expect(await shown(), [1]);
  });
}
