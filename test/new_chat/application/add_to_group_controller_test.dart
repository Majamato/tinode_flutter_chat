import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_actions_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/application/add_to_group_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/application/new_group_members_controller.dart';
import 'package:tinode_flutter_chat/src/new_chat/domain/search_result.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

const dave = 'usrDave';

SearchResult person(String id, String name) =>
    SearchResult(topic: id, kind: TopicKind.direct, title: name);

void main() {
  late FakeTinodeSession session;
  late ProviderContainer container;

  setUp(() async {
    session = FakeTinodeSession(
      chats: [
        chat(friends, name: 'Friends', lastMessageAt: at(2), mode: 'JRWPASDO'),
        chat('grpClosed', name: 'Closed', lastMessageAt: at(1), mode: 'JRWP'),
      ],
    );
    session.memberLists[friends] = [
      member(alice, name: 'Alice', mode: 'JRWPASDO'),
      member(bob, name: 'Bob'),
    ];
    container = await loggedInContainer(session)
      ..listen(chatListControllerProvider, (_, _) {})
      ..listen(chatControllerProvider(friends), (_, _) {})
      ..listen(newGroupMembersControllerProvider, (_, _) {})
      ..listen(addToGroupControllerProvider(friends), (_, _) {});
    await settle();
  });

  void pick(List<SearchResult> people) => people.forEach(
    container.read(newGroupMembersControllerProvider.notifier).toggle,
  );

  Future<bool> add() => container
      .read(addToGroupControllerProvider(friends).notifier)
      .addPicked();

  List<String> stillPicked() => [
    for (final m in container.read(newGroupMembersControllerProvider).members)
      m.topic,
  ];

  ChatFailure failure() => ChatFailure.of(
    container.read(addToGroupControllerProvider(friends)).error!,
  );

  test('only who has the S permission may add members', () {
    expect(container.read(canAddToGroupProvider(friends)), isTrue);
    expect(container.read(canAddToGroupProvider('grpClosed')), isFalse);
  });

  test('says who is in the group already', () {
    expect(container.read(isInGroupProvider(friends, bob)), isTrue);
    expect(container.read(isInGroupProvider(friends, carol)), isFalse);
  });

  test('those added show among the members and are unpicked', () async {
    pick([person(carol, 'Carol'), person(dave, 'Dave')]);
    expect(await add(), isTrue);
    await settle();

    expect(session.addedMembers[friends], [carol, dave]);
    expect(
      container.read(chatMemberIdsProvider(friends)),
      unorderedEquals([alice, bob, carol, dave]),
    );
    expect(stillPicked(), isEmpty);
  });

  test('who the server refuses stays picked, the rest is added', () async {
    session.refuseMembers.add(carol);
    pick([person(carol, 'Carol'), person(dave, 'Dave')]);
    expect(await add(), isFalse);

    expect(session.addedMembers[friends], [dave]);
    expect(stillPicked(), [carol]);
    expect(container.read(isInGroupProvider(friends, dave)), isTrue);
    expect(failure(), ChatFailure.rejected);
  });

  test('someone who got in meanwhile counts as added', () async {
    session.memberLists[friends]!.add(member(carol, name: 'Carol'));
    pick([person(carol, 'Carol')]);
    expect(await add(), isTrue);
    expect(stillPicked(), isEmpty);
    expect(container.read(isInGroupProvider(friends, carol)), isTrue);
  });

  test('offline nobody is added and everyone stays picked', () async {
    session.emitStatus(
      const Reconnecting(attempt: 1, retryIn: Duration(minutes: 1)),
    );
    pick([person(carol, 'Carol')]);
    expect(await add(), isFalse);

    expect(stillPicked(), [carol]);
    expect(failure(), ChatFailure.connectionLost);
  });

  test('with nobody picked it asks the server nothing', () async {
    expect(await add(), isFalse);
    expect(session.calls, isNot(contains(startsWith('addMember'))));
  });
}
