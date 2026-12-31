@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_preview_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/send_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_summary.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';

import 'group_chat_test.dart' show eventually, loginAs;

/// Edits against the real server (`../tinode-tests`): it keeps each as a
/// message of its own, so a deletion has to name them all.
void main() {
  test('bob sees the newest edit, and nothing once it is deleted', () async {
    final (alice, _) = await loginAs('alice');
    final (bob, bobId) = await loginAs('bob');
    // Alice owns the group, so she can delete for everyone.
    final session = alice.read(activeSessionProvider)!;
    final group = await session.createGroup(
      public: Profile(name: 'Edits ${DateTime.now().toIso8601String()}'),
    );
    await session.addMember(group, bobId);
    await session.detach(group);
    for (final container in [alice, bob]) {
      container.listen(chatControllerProvider(group), (_, _) {});
    }
    String? shown(ProviderContainer container, int seq) =>
        container.read(chatMessageProvider(group, seq))?.caption;

    // As the composer does.
    alice.listen(sendControllerProvider(group), (_, _) {});
    final send = alice.read(sendControllerProvider(group).notifier);
    await send.send('see you at noo');
    await eventually(
      "alice's message on bob's side",
      () => bob.read(chatControllerProvider(group)).seqs.isNotEmpty,
    );
    final seq = bob.read(chatControllerProvider(group)).seqs.single;

    await send.edit(seq, 'see you at noon');
    await eventually('edit', () => shown(bob, seq) == 'see you at noon');
    await send.edit(seq, 'see you at one');
    await eventually('second edit', () => shown(bob, seq) == 'see you at one');
    expect(bob.read(chatMessageProvider(group, seq))!.isEdited, isTrue);
    expect(bob.read(chatControllerProvider(group)).seqs, [seq]);
    await eventually(
      'nothing left in the outbox',
      () => alice.read(messageEditProvider(group, seq)) == null,
    );

    await alice.read(chatControllerProvider(group).notifier).delete({
      seq,
    }, forEveryone: true);
    await eventually(
      'gone for bob',
      () => bob.read(chatControllerProvider(group)).seqs.isEmpty,
    );

    // A device with nothing cached asks the server itself.
    final (fresh, _) = await loginAs('bob');
    final device = fresh.read(activeSessionProvider)!;
    await device.attach(group);
    expect(await device.history(group, limit: 32), isEmpty);
    await device.detach(group);
  });

  test("an edit never counts as unread in bob's chat list", () async {
    final (alice, aliceId) = await loginAs('alice');
    final (bob, bobId) = await loginAs('bob');
    bob
      ..listen(chatListControllerProvider, (_, _) {})
      ..listen(chatPreviewControllerProvider, (_, _) {});
    String? preview() => bob.read(chatPreviewControllerProvider)[aliceId]?.text;

    // The server announces nothing sent in the moment Bob connects.
    await eventually(
      "bob's list",
      () => bob.read(chatSummaryProvider(aliceId)) != null,
    );
    await Future<void>.delayed(const Duration(milliseconds: 500));

    alice
      ..listen(chatControllerProvider(bobId), (_, _) {})
      ..listen(sendControllerProvider(bobId), (_, _) {});
    final send = alice.read(sendControllerProvider(bobId).notifier);
    final text = 'edit ${DateTime.now().microsecondsSinceEpoch}';
    await send.send(text);
    await eventually("alice's message in bob's list", () => preview() == text);
    ChatSummary chat() => bob.read(chatSummaryProvider(aliceId))!;
    await eventually('it counts', () => chat().unread > 0);

    // Bob reads it, and is back in the list.
    final open = bob.listen(chatControllerProvider(aliceId), (_, _) {});
    await eventually('read', () => !chat().hasNews);
    open.close();
    await Future<void>.delayed(const Duration(milliseconds: 500));

    final shown = <int>{};
    bob.listen(
      chatListControllerProvider,
      (_, list) => shown.add(list.byTopic[aliceId]!.unread),
    );
    final before = chat().lastSeq;
    final seq = alice.read(chatControllerProvider(bobId)).seqs.last;
    await send.edit(seq, '$text!');
    await eventually('the edit', () => preview() == '$text!');
    await Future<void>.delayed(const Duration(milliseconds: 500));

    expect(chat().lastSeq, before + 1);
    expect(shown, {0});
  });
}
