@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/app/application/tinode_container.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_actions_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_members_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/send_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_exit.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_summary.dart';
import 'package:tinode_flutter_chat/src/chats/domain/load_status.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/session/application/session_controller.dart';
import 'package:tinode_flutter_chat/src/session/application/session_state.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_credentials.dart';

import 'account_test.dart' show signUp;
import 'group_chat_test.dart' show config, eventually;

// Runs against ../tinode-tests, like the others:
//   flutter test --tags integration --run-skipped --concurrency=1
// Each test signs up its own users and deletes them at the end.

/// Longer than the server keeps a chat loaded with nobody attached (4 s):
/// it tells the peer that an account was deleted only while it is loaded.
const unloaded = Duration(seconds: 6);

/// The user [login] on a device of their own; with the [stores] of an
/// earlier one, on that device again.
Future<ProviderContainer> device(
  String login, {
  MemoryChatStoreOpener? stores,
}) async {
  final container = createTinodeContainer(
    config: config,
    credentials: TinodeCredentials.password(login, 'secret1'),
    storeOpener: stores ?? MemoryChatStoreOpener(),
  );
  addTearDown(container.dispose);
  container.listen(sessionControllerProvider, (_, _) {});
  expect(
    await container.read(sessionControllerProvider.future),
    isA<SessionLoggedIn>(),
  );
  container.listen(chatListControllerProvider, (_, _) {});
  return container;
}

/// Writes [texts] to [topic] from [from], then closes the chat.
Future<void> write(
  ProviderContainer from,
  String topic,
  List<String> texts,
) async {
  final session = from.read(activeSessionProvider)!;
  await session.attach(topic);
  for (final text in texts) {
    await session.publish(topic, PlainText(text));
  }
  await session.detach(topic);
}

Future<void> deleteAccount(ProviderContainer user) =>
    user.read(sessionControllerProvider.notifier).deleteAccount();

ChatSummary? summary(ProviderContainer user, String topic) =>
    user.read(chatSummaryProvider(topic));

void openChat(ProviderContainer user, String topic) => user
  ..listen(chatControllerProvider(topic), (_, _) {})
  ..listen(sendControllerProvider(topic), (_, _) {});

Iterable<String> texts(ProviderContainer user, String topic) => user
    .read(chatControllerProvider(topic))
    .bySeq
    .values
    .map((m) => m.content.text);

/// The chat stays, read only, and still says who it was with.
Future<void> expectKept(
  ProviderContainer user,
  String topic, {
  required String name,
  required String text,
}) async {
  await eventually(
    'the chat is marked',
    () => summary(user, topic)?.isFormer ?? false,
  );
  final chat = summary(user, topic)!;
  expect(chat.canWrite, isFalse);
  expect(chat.title, name);
  expect(chat.online, isFalse);
  await eventually(
    'the chat can be read',
    () =>
        user.read(chatControllerProvider(topic)).status == LoadStatus.ready &&
        texts(user, topic).contains(text),
  );
  expect(user.read(chatControllerProvider(topic)).failure, isNull);
}

void main() {
  group('the other user of a direct chat deletes their account', () {
    test('while the chat is open', () async {
      final (ana, _, anaId) = await signUp('Ana');
      final (ben, _, benId) = await signUp('Ben');
      await write(ana, benId, ['hello']);
      openChat(ben, anaId);
      await eventually('ben reads it', () => texts(ben, anaId).isNotEmpty);

      await deleteAccount(ana);

      await expectKept(ben, anaId, name: 'Ana', text: 'hello');
    });

    test('while the server has the chat unloaded, then it is opened', () async {
      final (ana, _, anaId) = await signUp('Ana');
      final (ben, _, benId) = await signUp('Ben');
      await write(ana, benId, ['hello']);
      await eventually('it arrives', () => summary(ben, anaId)?.unread == 1);
      await Future<void>.delayed(unloaded);

      await deleteAccount(ana);
      await Future<void>.delayed(const Duration(seconds: 1));
      openChat(ben, anaId);

      await expectKept(ben, anaId, name: 'Ana', text: 'hello');
    });

    test('while away: opening the chat, then writing, tells', () async {
      final (ana, _, anaId) = await signUp('Ana');
      final (_, benLogin, benId) = await signUp('Ben');
      final stores = MemoryChatStoreOpener();
      final before = await device(benLogin, stores: stores);
      await write(ana, benId, ['hello']);
      openChat(before, anaId);
      await eventually('he reads it', () => texts(before, anaId).isNotEmpty);
      before.dispose();

      await deleteAccount(ana);
      final after = await device(benLogin, stores: stores);
      await eventually('the list', () => summary(after, anaId) != null);
      await after
          .read(activeSessionProvider)!
          .send(anaId, const PlainText('are you there?'));
      await eventually(
        'the chat is marked',
        () => summary(after, anaId)?.isFormer ?? false,
      );
      openChat(after, anaId);

      await expectKept(after, anaId, name: 'Ana', text: 'hello');
      expect(
        await after.read(activeSessionProvider)!.storedOutgoing(anaId),
        isEmpty,
      );
    });

    test('and the user signs in again', () async {
      final (ana, _, anaId) = await signUp('Ana');
      final (_, benLogin, benId) = await signUp('Ben');
      await write(ana, benId, ['one', 'two', 'three', 'four']);
      await Future<void>.delayed(unloaded);
      await deleteAccount(ana);

      final again = await device(benLogin);
      await eventually(
        'the chat is marked',
        () => summary(again, anaId)?.isFormer ?? false,
      );
      final chat = summary(again, anaId)!;
      expect(chat.unread, 0);
      expect(chat.isListed, isTrue);
      expect(chat.title, isNot(contains('usr')));
      openChat(again, anaId);
      await eventually(
        'the chat opens',
        () =>
            again.read(chatControllerProvider(anaId)).status ==
            LoadStatus.ready,
      );

      // Deleting it reaches the server: it doesn't come back.
      again.listen(chatActionsControllerProvider(anaId), (_, _) {});
      expect(
        await again
            .read(chatActionsControllerProvider(anaId).notifier)
            .exit(again.read(chatExitProvider(anaId))!),
        isTrue,
      );
      final third = await device(benLogin);
      await eventually(
        'the list loads',
        () => third.read(chatListControllerProvider).status == LoadStatus.ready,
      );
      expect(third.read(chatListControllerProvider).contains(anaId), isFalse);
    });
  });

  group('a group', () {
    test('of a member who deletes their account', () async {
      final (ana, _, anaId) = await signUp('Ana');
      final (ben, _, _) = await signUp('Ben');
      final session = ben.read(activeSessionProvider)!;
      final group = await session.createGroup(
        public: const Profile(name: 'Friends'),
      );
      await session.addMember(group, anaId);
      await session.detach(group);
      await write(ana, group, ['hello all']);
      await deleteAccount(ana);

      openChat(ben, group);
      await eventually(
        'the message stays',
        () => texts(ben, group).contains('hello all'),
      );
      await expectLater(
        session.description(anaId),
        throwsA(isA<ServerException>().having((e) => e.code, 'code', 404)),
      );
      final seq = ben
          .read(chatControllerProvider(group))
          .bySeq
          .entries
          .firstWhere((e) => e.value.content.text == 'hello all')
          .key;
      ben.listen(messageSenderProvider(group, seq), (_, _) {});
      await eventually(
        'its sender is said to be gone',
        () =>
            ben.read(messageSenderProvider(group, seq))?.accountDeleted ??
            false,
      );
      await session.deleteChat(group);
    });

    test('of a member who only left: their name stays', () async {
      final (ana, _, anaId) = await signUp('Ana');
      final (ben, _, _) = await signUp('Ben');
      final session = ben.read(activeSessionProvider)!;
      final group = await session.createGroup(
        public: const Profile(name: 'Friends'),
      );
      await session.addMember(group, anaId);
      await session.detach(group);
      await write(ana, group, ['bye']);
      final anas = ana.read(activeSessionProvider)!;
      await anas.attach(group);
      await anas.leaveChat(group);

      openChat(ben, group);
      await eventually('the message', () => texts(ben, group).contains('bye'));
      final seq = ben
          .read(chatControllerProvider(group))
          .bySeq
          .entries
          .firstWhere((e) => e.value.content.text == 'bye')
          .key;
      ben.listen(messageSenderProvider(group, seq), (_, _) {});
      await eventually(
        'its sender has a name',
        () => ben.read(messageSenderProvider(group, seq))?.name == 'Ana',
      );
      await session.deleteChat(group);
    });

    test('whose owner deletes their account while a member is away', () async {
      final (ana, _, _) = await signUp('Ana');
      final (_, benLogin, benId) = await signUp('Ben');
      final session = ana.read(activeSessionProvider)!;
      final group = await session.createGroup(
        public: const Profile(name: 'Doomed'),
      );
      await session.addMember(group, benId);
      await session.detach(group);
      await write(ana, group, ['hello all']);
      final stores = MemoryChatStoreOpener();
      final before = await device(benLogin, stores: stores);
      await eventually('the group', () => summary(before, group) != null);
      openChat(before, group);
      await eventually('he reads it', () => texts(before, group).isNotEmpty);
      before.dispose();

      await deleteAccount(ana);
      final after = await device(benLogin, stores: stores);
      await eventually('the list', () => summary(after, group) != null);
      openChat(after, group);

      await expectKept(after, group, name: 'Doomed', text: 'hello all');
      expect(after.read(chatExitProvider(group)), ChatExit.deleteFormerGroup);
    });
  });

  group('no account was deleted', () {
    test('the other user deletes only their side of the chat', () async {
      final (ana, _, anaId) = await signUp('Ana');
      final (ben, _, benId) = await signUp('Ben');
      await write(ana, benId, ['hello']);
      openChat(ben, anaId);
      await eventually('ben reads it', () => texts(ben, anaId).isNotEmpty);

      await ana.read(activeSessionProvider)!.deleteChat(benId);
      await Future<void>.delayed(const Duration(seconds: 2));

      expect(summary(ben, anaId)!.isFormer, isFalse);
      expect(summary(ben, anaId)!.canWrite, isTrue);
    });

    test('the user deletes the chat on another device', () async {
      final (ana, _, anaId) = await signUp('Ana');
      final (ben, benLogin, benId) = await signUp('Ben');
      await write(ana, benId, ['hello']);
      final other = await device(benLogin);
      await eventually('it arrives', () => summary(other, anaId) != null);
      await eventually('and here', () => summary(ben, anaId) != null);

      await other.read(activeSessionProvider)!.deleteChat(anaId);

      await eventually('it goes', () => summary(ben, anaId) == null);
      expect(await ben.read(activeSessionProvider)!.storedChatList(), isEmpty);
    });

    test('the other user has no name', () async {
      final (ana, _, anaId) = await signUp('Ana');
      final (_, benLogin, benId) = await signUp('Ben');
      await write(ana, benId, ['hello']);
      await ana
          .read(activeSessionProvider)!
          .updateProfile(const Profile(name: ''));

      final again = await device(benLogin);
      await eventually('it shows', () => summary(again, anaId)?.unread == 1);
      await Future<void>.delayed(const Duration(seconds: 1));

      expect(summary(again, anaId)!.isFormer, isFalse);
      expect(summary(again, anaId)!.canWrite, isTrue);
    });
  });
}
