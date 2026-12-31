import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_exit.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_summary.dart';
import 'package:tinode_flutter_chat/src/offline/domain/chat_merge.dart';

import '../../support/fixtures.dart';

void main() {
  ChatExit exitOf(String topic, {String mode = 'JRWPS'}) =>
      ChatExit.of(ChatSummary.fromSubscription(chat(topic, mode: mode)));

  test('a 1:1 chat is deleted for the user', () {
    expect(exitOf(bob), ChatExit.deleteChat);
  });

  test('one with a deleted account is deleted on the server too', () {
    expect(
      ChatExit.of(
        ChatSummary.fromSubscription(loseChat(chat(bob, name: 'Bob'))),
      ),
      ChatExit.deleteOrphanedChat,
    );
    expect(
      ChatExit.of(ChatSummary.fromSubscription(loseChat(chat(friends)))),
      ChatExit.deleteFormerGroup,
    );
  });

  test('the owner deletes a group, anyone else leaves it', () {
    expect(exitOf(friends, mode: 'JRWPASDO'), ChatExit.deleteGroup);
    expect(exitOf(friends), ChatExit.leaveGroup);
    expect(exitOf(channel, mode: 'JRP'), ChatExit.leaveGroup);
  });
}
