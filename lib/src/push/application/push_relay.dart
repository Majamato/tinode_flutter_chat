import 'dart:async';
import 'dart:developer';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_session.dart';
import 'package:tinode_flutter_chat/src/push/application/push_inputs.dart';
import 'package:tinode_flutter_chat/src/push/data/push_relay_port.dart';
import 'package:tinode_flutter_chat/src/push/domain/tinode_push_names.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/session/application/background_policy.dart';
import 'package:tinode_flutter_chat/src/session/application/credentials_controller.dart';
import 'package:tinode_flutter_chat/src/session/application/session_inputs.dart';
import 'package:tinode_flutter_chat/src/session/data/tinode_session.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_credentials.dart';

part 'push_relay.g.dart';

/// How long the app's session may take over a push handed to it, within
/// the push service's own budget for the handler.
const appPushTimeout = Duration(seconds: 12);

/// Takes the pushes the host's push service receives, on screen or in its
/// background isolate, while the app lives in this process
/// (`TinodeMessages`), through the port it names after the server
/// ([pushPortNamesProvider]): the logged-in session handles them on its own
/// connection. A suspended one stays so, since attaching `me` again would
/// show the user online: it fetches over a connection apart
/// ([ChatSession.applyPushApart]).
@Riverpod(keepAlive: true)
class PushRelay extends _$PushRelay {
  @override
  void build() {
    final session = ref.watch(activeSessionProvider);
    if (session == null) {
      return;
    }
    final server = ref.watch(tinodeConfigProvider).server;
    final port = AppPushPort.open(
      ref.watch(pushPortNamesProvider),
      server,
      (push) => _apply(session, push),
    );
    ref.onDispose(port.close);
  }

  /// Another session of the logged-in user, with the token of the last login.
  Future<TinodeSession> _connect() async {
    final credentials = ref.read(credentialsControllerProvider);
    if (credentials is! TokenCredentials) {
      throw StateError('No token to fetch a push with.');
    }
    final connected = await ref.read(sessionConnectorProvider)(
      ref.read(tinodeConfigProvider).copyWith(background: true),
    );
    try {
      await connected.loginToken(credentials.token);
      return connected;
    } on Object {
      unawaited(connected.close());
      rethrow;
    }
  }

  /// Whether the user has the chat [topic] open, and the app on screen.
  bool _onScreen(String topic) =>
      ref.mounted &&
      ref.read(backgroundPolicyProvider) &&
      ref.exists(chatControllerProvider(topic));

  Future<TinodePushNames> _apply(ChatSession session, TinodePush push) async {
    final apart = session.status is Suspended;
    try {
      await ref
          .read(backgroundPolicyProvider.notifier)
          .holdOpen(
            () =>
                (apart
                        ? session.applyPushApart(push, _connect)
                        : session.applyPush(push))
                    .timeout(appPushTimeout),
          );
    } on Object catch (e, stackTrace) {
      log(
        'Could not catch up after a push',
        name: 'tinode_flutter_chat',
        error: e,
        stackTrace: stackTrace,
      );
    }
    if (push case ReadPush(:final topic, seq: final seq?) when ref.mounted) {
      ref.read(chatListControllerProvider.notifier).markRead(topic, seq);
    }
    if (apart && ref.mounted) {
      await ref
          .read(chatListControllerProvider.notifier)
          .showStored(push.topic);
    }
    final names = await session.storedPushNames(push);
    return TinodePushNames(
      chat: names.chat,
      sender: names.sender,
      notify: names.notify && !_onScreen(push.topic),
    );
  }
}
