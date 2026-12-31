import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_database.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store.dart';
import 'package:tinode_flutter_chat/src/search/domain/message_match.dart';

import '../../support/fixtures.dart';
import 'generated_migrations/schema.dart';

// The schemas come from drift_schemas/. After a schema change: dump it,
// then `dart run drift_dev schema generate drift_schemas/
// test/offline/data/generated_migrations/`.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  for (final from in [1, 2, 3, 4]) {
    test('v$from upgrades to the current schema', () async {
      final db = ChatDatabase(await verifier.startAt(from));
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 5);
    });
  }

  test('a v1 cache keeps its data and gains members', () async {
    const stored =
        '{"topic":"$bob","seq":3,"ts":"2026-10-04T09:03:00.000Z",'
        '"content":"hi"}';
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase
      ..execute('INSERT INTO chats (topic, json) VALUES (?, ?)', [
        bob,
        '{"topic":"$bob","seq":3}',
      ])
      ..execute('INSERT INTO messages (topic, seq, json) VALUES (?, ?, ?)', [
        bob,
        3,
        stored,
      ]);

    final store = ChatStore(ChatDatabase(schema.newConnection()));
    addTearDown(store.close);
    expect((await store.chat(bob))?.lastSeq, 3);
    expect(
      (await store.messagesIn(bob, from: 1, before: 9, limit: 9)).single.seq,
      3,
    );
    await store.putMember(friends, member(bob, name: 'Bob'));
    expect((await store.members(friends)).single.public?.name, 'Bob');
  });

  test('a v3 cache keeps its chats and gains the profile', () async {
    final schema = await verifier.schemaAt(3);
    schema.rawDatabase.execute(
      'INSERT INTO chats (topic, json) VALUES (?, ?)',
      [bob, '{"topic":"$bob","seq":3}'],
    );

    final store = ChatStore(ChatDatabase(schema.newConnection()));
    addTearDown(store.close);
    expect((await store.chat(bob))?.lastSeq, 3);
    expect(await store.ownProfile(), isNull);
    await store.putOwnProfile(const Profile(name: 'Alice'));
    await store.putOwnProfile(const Profile(name: 'Alicia'));
    expect((await store.ownProfile())?.name, 'Alicia');
  });

  test('a v2 cache makes its stored messages searchable', () async {
    const drafty =
        '{"topic":"$bob","seq":2,"ts":"2026-10-04T09:02:00.000Z",'
        '"content":{"txt":"Un café"}}';
    const update =
        '{"topic":"$bob","seq":3,"ts":"2026-10-04T09:03:00.000Z",'
        '"head":{"replace":":2"},"content":"café update"}';
    final schema = await verifier.schemaAt(2);
    schema.rawDatabase
      ..execute('INSERT INTO chats (topic, json) VALUES (?, ?)', [
        bob,
        '{"topic":"$bob","seq":3}',
      ])
      ..execute('INSERT INTO messages (topic, seq, json) VALUES (?, ?, ?)', [
        bob,
        2,
        drafty,
      ])
      ..execute('INSERT INTO messages (topic, seq, json) VALUES (?, ?, ?)', [
        bob,
        3,
        update,
      ]);

    final store = ChatStore(ChatDatabase(schema.newConnection()));
    addTearDown(store.close);
    final found = await store.searchMessages(
      bob,
      messageMatch('cafe update')!,
      limit: 5,
    );
    expect([for (final f in found) f.seq], [2]);
  });

  test('a v4 cache keeps its data and searches edits by their text', () async {
    final schema = await verifier.schemaAt(4);
    for (final (seq, json) in [
      (1, '{"topic":"$bob","seq":1,"from":"$bob","content":"lunch at one"}'),
      (2, '{"topic":"$bob","seq":2,"from":"$bob","content":"see you"}'),
      (
        3,
        '{"topic":"$bob","seq":3,"from":"$bob","head":{"replace":":1"},'
            '"content":"lunch at two"}',
      ),
    ]) {
      schema.rawDatabase.execute(
        'INSERT INTO messages (topic, seq, json) VALUES (?, ?, ?)',
        [
          bob,
          seq,
          json.replaceFirst('"seq"', '"ts":"2026-10-04T09:03:00.000Z","seq"'),
        ],
      );
    }
    schema.rawDatabase.execute(
      'INSERT INTO chats (topic, json) VALUES (?, ?)',
      [bob, '{"topic":"$bob","seq":3}'],
    );

    final store = ChatStore(ChatDatabase(schema.newConnection()));
    addTearDown(store.close);
    Future<List<int>> search(String text) async => [
      for (final found in await store.searchMessages(
        bob,
        messageMatch(text)!,
        limit: 5,
      ))
        found.seq,
    ];
    expect((await store.chat(bob))?.lastSeq, 3);
    expect(
      await store.messagesIn(bob, from: 1, before: 9, limit: 9),
      hasLength(3),
    );
    expect(await search('two'), [1]);
    expect(await search('one'), isEmpty);
    expect(await search('see'), [2]);
  });
}
