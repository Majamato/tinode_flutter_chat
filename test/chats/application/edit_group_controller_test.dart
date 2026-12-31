import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/edit_group_controller.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

import '../../support/fake_attachment_picker.dart';
import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/test_container.dart';

void main() {
  late FakeTinodeSession session;
  late ProviderContainer container;

  setUp(() async {
    session = FakeTinodeSession(
      chats: [
        chat(bob, name: 'Bob', lastMessageAt: at(1)),
        chat(friends, name: 'Friends', lastMessageAt: at(2), mode: 'JRWPASDO'),
        chat('grpOther', name: 'Other', lastMessageAt: at(3)),
      ],
    );
    session.descriptions[friends] = const TopicDescription(
      public: Profile(
        name: 'Friends',
        note: 'Since 2020',
        photo: ProfilePhoto(type: 'png', ref: '/v0/file/s/old.png'),
      ),
    );
    container = await loggedInContainer(session)
      ..listen(chatListControllerProvider, (_, _) {})
      ..listen(editGroupControllerProvider(friends), (_, _) {});
    await settle();
  });

  EditGroupController controller() =>
      container.read(editGroupControllerProvider(friends).notifier);

  Profile? saved() => session.descriptions[friends]?.public;

  final photo = pickedFile(
    'hills.jpg',
    [1, 2, 3],
    mimeType: 'image/jpeg',
    isImage: true,
  );

  test('only the owner of a group may edit it', () {
    expect(container.read(canEditGroupProvider(friends)), isTrue);
    expect(container.read(canEditGroupProvider('grpOther')), isFalse);
    expect(container.read(canEditGroupProvider(bob)), isFalse);
  });

  test('a group the user is no longer in cannot be edited', () async {
    session.emitPresence(
      const PresMessage(
        topic: 'me',
        event: PresenceEvent.gone,
        source: friends,
      ),
    );
    await settle();
    expect(container.read(canEditGroupProvider(friends)), isFalse);
  });

  test('a new name keeps the photo and the rest, and shows at once', () async {
    expect(await controller().save(name: '  Hikers '), isTrue);
    await settle();

    expect(saved()?.name, 'Hikers');
    expect(saved()?.note, 'Since 2020');
    expect(saved()?.photo?.ref, '/v0/file/s/old.png');
    expect(container.read(chatSummaryProvider(friends))?.title, 'Hikers');
    expect(session.calls, isNot(contains(startsWith('upload'))));
  });

  test('a new photo is uploaded first, then set with the name', () async {
    expect(await controller().save(name: 'Friends', photo: photo), isTrue);
    await settle();

    expect(
      session.calls,
      containsAllInOrder(['upload hills.jpg', 'updateGroup $friends Friends']),
    );
    expect(saved()?.photo?.type, 'jpeg');
    expect(saved()?.photo?.ref, startsWith('/v0/file/s/fake'));
    expect(
      container.read(chatSummaryProvider(friends))?.photo?.ref,
      saved()?.photo?.ref,
    );
  });

  test('a failed upload changes nothing', () async {
    session.failUpload = const ConnectionClosedException('gone');
    expect(await controller().save(name: 'Hikers', photo: photo), isFalse);

    expect(session.calls, isNot(contains(startsWith('updateGroup'))));
    expect(saved()?.name, 'Friends');
    expect(
      ChatFailure.of(
        container.read(editGroupControllerProvider(friends)).error!,
      ),
      ChatFailure.connectionLost,
    );
  });

  test('a group that has this name already counts as saved', () async {
    session.failUpdateGroup = const ServerException(304, 'not modified');
    expect(await controller().save(name: 'Friends'), isTrue);
  });

  test('a refusal keeps the name', () async {
    session.failUpdateGroup = const ServerException(403, 'denied');
    expect(await controller().save(name: 'Hikers'), isFalse);
    await settle();
    expect(container.read(chatSummaryProvider(friends))?.title, 'Friends');
  });

  test('a blank name saves nothing', () async {
    expect(await controller().save(name: '  '), isFalse);
    expect(session.calls, isNot(contains(startsWith('updateGroup'))));
  });

  test('a save goes on when its screen closes, and shows', () async {
    final hold = session.holdUpdateGroup = Completer<void>();
    final subscription = container.listen(
      editGroupControllerProvider('grpOther'),
      (_, _) {},
    );
    // As the owner would: the fake doesn't check.
    final done = container
        .read(editGroupControllerProvider('grpOther').notifier)
        .save(name: 'Hikers');
    await settle();
    subscription.close();
    await settle();
    hold.complete();

    expect(await done, isTrue);
    await settle();
    expect(container.read(chatSummaryProvider('grpOther'))?.title, 'Hikers');
  });
}
