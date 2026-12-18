import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/app/presentation/isolate_port_names.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/src/push/application/message_push_handler.dart';
import 'package:tinode_flutter_chat/src/push/domain/tinode_push_names.dart';
import 'package:tinode_flutter_chat/src/session/data/client_tinode_session.dart';

/// New messages announced by push: fetched into the chats kept on the
/// device and marked received, so the sender sees them delivered and the
/// chat shows them even offline.
///
/// Hand every push to [handlePush]: those of your push service's background
/// handler, after `TinodeCalls.handlePush`, and those that arrive while the
/// app is on screen. [TinodePushNames.notify] says whether to tell the user,
/// e.g. not for the chat they have open. In the background show the
/// notification at once with [cachedNames], then better with what
/// [handlePush] returns, which may know more, e.g. a chat new to the device.
/// On screen wait for [handlePush]. Take notifications back with
/// `TinodeChat.onChatRead`:
///
/// ```dart
/// @pragma('vm:entry-point')
/// Future<void> onBackgroundPush(RemoteMessage message) async {
///   final push = TinodePush.tryParse(message.data);
///   if (push == null) return;
///   final token = await readToken();
///   if (await TinodeCalls.handlePush(push, config: config, token: token)) {
///     return;
///   }
///   final cached = await TinodeMessages.cachedNames(push, config: config);
///   final shown = cached?.notify ?? false;
///   if (shown) await showNotification(push, cached);
///   final names = await TinodeMessages.handlePush(
///     push,
///     config: config,
///     token: token,
///   );
///   if (names != null && names.notify && !(shown && names == cached)) {
///     await showNotification(push, names, quietly: shown);
///   }
/// }
///
/// Future<void> onScreenPush(RemoteMessage message) async {
///   final push = TinodePush.tryParse(message.data);
///   if (push == null) return;
///   final names = await TinodeMessages.handlePush(
///     push,
///     config: config,
///     token: await readToken(),
///   );
///   if (names?.notify ?? false) await showNotification(push, names);
/// }
/// ```
abstract final class TinodeMessages {
  /// Fetches what [push] announces for the user who last logged in to
  /// [config]'s server, with their saved [token]:
  ///
  /// - a new message: the chat's new messages and its delete log, then the
  ///   received marker, sent while the chat is attached;
  /// - a read marker (`ReadPush`): kept, with no connection;
  /// - a new chat (`SubscriptionPush`): that chat, with its name.
  ///
  /// While the app lives in this process, its own session does it, opened
  /// for as long as it takes if it was suspended, which doesn't show the
  /// user online; otherwise this logs in for the fetch and leaves. A
  /// message the device marked received already needs no connection. It
  /// never sends what the user wrote offline: the app does when it opens.
  /// Best effort, within 15 seconds: a failure leaves the catching up to
  /// the app.
  ///
  /// Returns the names the notification can show, from the chats kept on
  /// the device, and whether to show one; null when it doesn't handle
  /// [push] (a call: see `TinodeCalls`), with no [token], or with no user
  /// on the device.
  static Future<TinodePushNames?> handlePush(
    TinodePush push, {
    required TinodeConfig config,
    required String? token,
  }) => handleMessagePush(
    push,
    config: config,
    token: token,
    storeOpener: const DeviceChatStoreOpener(),
    connect: ClientTinodeSession.connect,
    portNames: const IsolatePortNames(),
  );

  /// The names the chats kept on the device give a notification of [push],
  /// for the user who last logged in to [config]'s server: read at once,
  /// without the server, so the notification can show before [handlePush]
  /// is done. Its [TinodePushNames.notify] goes by the server's
  /// `TinodePush.silent`, which [handlePush] may know better. It names
  /// nothing when the chats can't be read within 2 seconds, and is null with
  /// no user on the device.
  static Future<TinodePushNames?> cachedNames(
    TinodePush push, {
    required TinodeConfig config,
  }) => cachedPushNames(
    push,
    server: config.server,
    storeOpener: const DeviceChatStoreOpener(),
  );
}
