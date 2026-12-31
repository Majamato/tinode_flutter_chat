import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_database.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store.dart';
import 'package:tinode_flutter_chat/src/search/domain/message_match.dart';
import 'package:tinode_flutter_chat/src/search/domain/message_snippet.dart';

import '../../support/fixtures.dart';

void main() {
  late ChatStore store;

  setUp(() async {
    store = ChatStore(ChatDatabase(NativeDatabase.memory()));
    addTearDown(store.close);
    await store.replaceChats([chat(bob), chat(friends)]);
  });

  Future<List<int>> search(String input, {String topic = bob}) async => [
    for (final found in await store.searchMessages(
      topic,
      messageMatch(input)!,
      limit: 20,
    ))
      found.seq,
  ];

  test('finds words by their start, all of them, ignoring accents', () async {
    await store.putMessages(bob, [
      message(bob, 1, text: 'Hello, world'),
      message(bob, 2, text: 'Un café con leche'),
      message(bob, 3, text: 'hello there'),
    ]);

    expect(await search('hel wor'), [1]);
    expect(await search('cafe'), [2]);
    expect(await search('CAFÉ'), [2]);
    expect(await search('nothing'), isEmpty);
  });

  test('marks the matches in the snippet', () async {
    await store.putLive(message(bob, 1, text: 'see you at the café'));

    final [found] = await store.searchMessages(
      bob,
      messageMatch('cafe')!,
      limit: 5,
    );
    expect(found.snippet.parts, const [
      SnippetPart('see you at the '),
      SnippetPart('café', match: true),
    ]);
    expect((found.from, found.time), (bob, at(1)));
  });

  test('reads Drafty text', () async {
    await store.putMessages(bob, [
      DataMessage(
        topic: bob,
        seq: 1,
        from: bob,
        time: at(1),
        content: const DraftyContent(Drafty(text: 'holiday photos')),
      ),
    ]);

    expect(await search('holiday'), [1]);
  });

  group('an edited message', () {
    DataMessage edit(
      int seq,
      String text, {
      int of = 1,
      String from = bob,
      CallState? call,
    }) => DataMessage(
      topic: bob,
      seq: seq,
      from: from,
      time: at(seq),
      head: MessageHead(replaces: ':$of', callState: call),
      content: PlainText(text),
    );

    test('is found by its new text only, as one message', () async {
      await store.putLive(message(bob, 1, text: 'holiday photos'));
      await store.putLive(edit(2, 'holiday plans'));

      expect(await search('plans'), [1]);
      expect(await search('photos'), isEmpty);
      expect(await search('holiday'), [1]);
    });

    test('is found the same when its edits came first', () async {
      await store.putMessages(bob, [edit(3, 'third'), edit(2, 'second')]);
      expect(await search('third'), isEmpty);
      await store.putMessages(bob, [message(bob, 1, text: 'first')]);

      expect(await search('third'), [1]);
      expect(await search('second'), isEmpty);
      expect(await search('first'), isEmpty);
    });

    test('keeps its newest text when it or an edit is stored again', () async {
      final original = message(bob, 1, text: 'first');
      await store.putMessages(bob, [original, edit(2, 'second')]);
      await store.putMessages(bob, [edit(3, 'third')]);
      await store.putMessages(bob, [original, edit(2, 'second')]);

      expect(await search('third'), [1]);
      expect(await search('first'), isEmpty);
      expect(await search('second'), isEmpty);
    });

    test('has its text before once an edit is deleted', () async {
      await store.putMessages(bob, [
        message(bob, 1, text: 'first'),
        edit(2, 'second'),
      ]);
      await store.deleteMessages(bob, [const SeqRange.single(2)]);

      expect(await search('second'), isEmpty);
      expect(await search('first'), [1]);
    });

    test('is not found once deleted, with its edits left', () async {
      await store.putMessages(bob, [
        message(bob, 1, text: 'first'),
        edit(2, 'second'),
      ]);
      await store.deleteMessages(bob, [const SeqRange.single(1)]);

      expect(await search('first'), isEmpty);
      expect(await search('second'), isEmpty);
    });

    test('ignores edits by someone else and states of a call', () async {
      await store.putMessages(bob, [
        message(bob, 1, text: 'first'),
        edit(2, 'forged', from: alice),
        edit(3, 'called', call: CallState.finished),
      ]);

      expect(await search('first'), [1]);
      expect(await search('forged'), isEmpty);
      expect(await search('called'), isEmpty);
    });

    test('stays in its own chat', () async {
      await store.putMessages(friends, [message(friends, 1, text: 'first')]);
      await store.putMessages(bob, [edit(2, 'second')]);

      expect(await search('first', topic: friends), [1]);
      expect(await search('second', topic: friends), isEmpty);
    });
  });

  test('newest first, in one chat only, page after page', () async {
    await store.putMessages(bob, [
      message(bob, 1, text: 'lunch?'),
      message(bob, 2, text: 'no'),
      message(bob, 3, text: 'lunch at one'),
    ]);
    await store.putMessages(friends, [
      message(friends, 7, text: 'lunch tomorrow'),
    ]);

    expect(await search('lunch'), [3, 1]);
    expect(await search('lunch', topic: friends), [7]);

    final first = await store.searchMessages(
      bob,
      messageMatch('lunch')!,
      limit: 1,
    );
    final rest = await store.searchMessages(
      bob,
      messageMatch('lunch')!,
      limit: 1,
      before: first.last.seq,
    );
    expect([for (final f in rest) f.seq], [1]);
  });

  test('deleted and replaced messages are found as they are now', () async {
    await store.putMessages(bob, [
      message(bob, 1, text: 'secret plan'),
      message(bob, 2, text: 'first draft'),
    ]);
    await store.deleteMessages(bob, [const SeqRange.single(1)]);
    await store.putLive(message(bob, 2, text: 'final version'));

    expect(await search('secret'), isEmpty);
    expect(await search('draft'), isEmpty);
    expect(await search('final'), [2]);
  });

  test('a forgotten chat takes its messages out of the search', () async {
    await store.putMessages(bob, [message(bob, 1, text: 'see you')]);
    expect(await search('see'), [1]);

    await store.deleteChat(bob);
    expect(await search('see'), isEmpty);
  });
}
