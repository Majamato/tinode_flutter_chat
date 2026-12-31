import 'dart:async';

import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_list_state.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_summary.dart';
import 'package:tinode_flutter_chat/src/chats/domain/load_status.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_session.dart';
import 'package:tinode_flutter_chat/src/offline/domain/latest_message.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outbox_event.dart';
import 'package:tinode_flutter_chat/src/offline/domain/uncounted_seqs.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/shared/application/build_lifetime.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

part 'chat_list_controller.g.dart';

/// How long a chat's unread count waits for the messages the server only
/// announced: the session fetches them after a second.
const unreadCheckTimeout = Duration(seconds: 3);

/// The chat list of the logged-in user: shown from the cache first, then
/// synced with the server, kept current from `me` presence and from the
/// messages of attached chats, and synced again after a reconnect.
///
/// Who is online comes from the sync and then from `pres on` / `off`; the
/// cached list shows everyone offline until the sync. Last seen comes from
/// the cache and the sync, and is now when `pres off` arrives. The session
/// drops all of it while the host turns presence off, and a peer who hides
/// theirs shows none (`ChatSummary.presenceHidden`).
///
/// It also tells the senders their messages reached this device (`note
/// recv`) as they arrive live. A chat that isn't attached is marked by the
/// session when a `pres msg` makes it fetch the chat: the server keeps a
/// marker only while the chat is attached.
///
/// A presence event about one chat (a new chat, a changed profile or
/// access) fetches that chat alone; the whole list syncs only when the
/// link comes up and on [refresh].
///
/// A chat's unread count leaves out what isn't an unread message (see
/// `uncountedBy`), such as how a call ended, or a call that was answered
/// or declined, or an edit. A `pres msg` and a sync tell only the new last
/// seq, so the count waits until the cache has the messages, or
/// [unreadCheckTimeout] is over: an edit would show as an unread message
/// for a moment.
///
/// A direct chat without messages isn't shown (`ChatSummary.isListed`), but
/// for one whose first message still waits in the outbox.
///
/// It subscribes to the streams before loading, so nothing that arrives
/// during the load is lost. Offline, the cached list stays as it is.
@Riverpod(keepAlive: true)
class ChatListController extends _$ChatListController {
  late BuildLifetime _lifetime;
  ChatSession? _session;

  /// Whether this build attached `me`; the client keeps it attached
  /// across reconnects from then on.
  var _attachedMe = false;

  /// Each chat's `ChatSummary.uncountedSeqs`, kept apart since the list is
  /// rebuilt from subscriptions, which don't have them.
  var _uncounted = <String, Set<int>>{};

  /// The chats with a message in the outbox (`ChatSummary.hasUnsent`), kept
  /// apart likewise.
  final _unsent = <String>{};

  /// Each chat's `ChatSummary.uncheckedFrom`, kept apart likewise.
  final _uncheckedFrom = <String, int>{};
  final _checkTimers = <String, Timer>{};

  /// The chats to read [_uncounted] of again.
  final _changed = <String>{};

  @override
  ChatListState build() {
    final lifetime = _lifetime = BuildLifetime(ref);
    final session = ref.watch(activeSessionProvider);
    final me = ref.watch(currentUserIdProvider);
    _session = session;
    if (session == null || me == null) {
      return const ChatListState.loading().failed(ChatFailure.connectionLost);
    }

    _attachedMe = false;
    _uncounted = {};
    _unsent.clear();
    _changed.clear();
    _uncheckedFrom.clear();
    final subscriptions = [
      session.presence
          .where((p) => p.topic == 'me')
          .listen((p) => _onPresence(session, p, me: me)),
      session.messages.listen((m) => _onMessage(session, m, me: me)),
      session.storedChanges.listen(
        (topic) => _queueUncounted(session, topic, lifetime),
      ),
      session.outbox.listen((event) => _onOutbox(session, event, lifetime)),
      session.endedChats.listen(
        (end) => switch (end.kept) {
          final kept? => _put(kept),
          null => remove(end.topic),
        },
      ),
      // Presence missed while the link was down is never replayed.
      session.statusChanges
          .where((s) => s is Connected)
          .listen((_) => unawaited(_sync(session, lifetime))),
    ];
    ref.onDispose(() {
      for (final s in subscriptions) {
        unawaited(s.cancel());
      }
      for (final timer in _checkTimers.values) {
        timer.cancel();
      }
      _checkTimers.clear();
    });
    unawaited(_load(session, lifetime));
    return const ChatListState.loading();
  }

  /// Loads the list again, e.g. after a failure.
  void reload() => ref.invalidateSelf();

  /// Syncs the list with the server, keeping what it shows meanwhile.
  void refresh() {
    if (_session case final session?) {
      unawaited(_sync(session, _lifetime));
    }
  }

  /// Fetches the chat [topic] alone and shows it, e.g. one this user just
  /// started: the server sends its creator no presence for it.
  void refreshChat(String topic) {
    if (_session case final session?) {
      unawaited(_fetchChat(session, topic, _lifetime));
    }
  }

  /// Shows the chat [topic] as the cache has it, e.g. once a push was
  /// fetched with the link down, when no presence tells.
  Future<void> showStored(String topic) async {
    final lifetime = _lifetime;
    final stored = await _session?.storedChatList();
    final chat = stored?.where((chat) => chat.topic == topic).firstOrNull;
    if (chat != null && lifetime.isActive) {
      _put(chat);
    }
  }

  /// The chat [topic] is gone for this user: deleted, or left.
  void remove(String topic) => state = state.without(topic);

  /// The peer of the direct chat [topic] was last online at [when], e.g. as
  /// the chat's description says.
  void markSeen(String topic, DateTime when) =>
      state = state.update(topic, (chat) => chat.withLastSeen(when));

  /// The user read [topic] up to [seq] on this device.
  void markRead(String topic, int seq) =>
      state = state.update(topic, (chat) => chat.withRead(seq));

  Future<void> _load(ChatSession session, BuildLifetime lifetime) async {
    try {
      final cached = await session.storedChatList();
      final updates = await session.storedUncountedSeqs();
      for (final Subscription(:topic!) in cached.where(
        (chat) => !ChatSummary.fromSubscription(chat).isListed,
      )) {
        if ((await session.storedOutgoing(topic)).isNotEmpty) {
          _unsent.add(topic);
        }
      }
      if (lifetime.isActive) {
        // A chat read again meanwhile is newer than this first read.
        _uncounted = {...updates, ..._uncounted};
        if (cached.isNotEmpty) {
          state = state.loaded(cached.map(_summary));
        }
      }
    } on Object {
      // The cache is a convenience: the server fills the list instead.
    }
    await _sync(session, lifetime);
  }

  /// Attaches `me` if this build has not yet, and syncs the list with the
  /// server. A failure fails the list only when there is nothing to show.
  Future<void> _sync(ChatSession session, BuildLifetime lifetime) async {
    try {
      if (!_attachedMe) {
        await session.attach('me');
        if (!lifetime.isActive) {
          return;
        }
        _attachedMe = true;
      }
      final chats = await session.chatList();
      if (lifetime.isActive) {
        for (final chat in chats) {
          _awaitCheck(session, chat.topic!, chat.lastSeq, lifetime);
        }
        state = state.loaded(chats.map(_summary));
      }
    } on Object catch (e) {
      if (lifetime.isActive && state.status != LoadStatus.ready) {
        state = state.failed(ChatFailure.of(e));
      }
    }
  }

  Future<void> _fetchChat(
    ChatSession session,
    String topic,
    BuildLifetime lifetime,
  ) async {
    try {
      final chat = await session.chat(topic);
      if (!lifetime.isActive) {
        return;
      }
      if (chat != null) {
        _put(chat);
      } else if (TopicKind.of(topic) == TopicKind.group) {
        state = state.update(topic, (chat) => chat.asFormer());
      }
    } on Object {
      // The next sync brings it.
    }
  }

  /// Shows [chat] as the session holds it, new or in place of the one
  /// shown. Last seen never moves back: the description may have told more.
  /// A chat that came to its end has none.
  void _put(Subscription chat) {
    if (_session case final session?) {
      _awaitCheck(session, chat.topic!, chat.lastSeq, _lifetime);
    }
    final fresh = _summary(chat);
    state = state.put(switch (state.byTopic[fresh.topic]?.lastSeen) {
      final seen? when !fresh.isFormer => fresh.withLastSeen(seen),
      _ => fresh,
    });
  }

  ChatSummary _summary(Subscription chat) => ChatSummary.fromSubscription(chat)
      .withUncounted(_uncounted[chat.topic] ?? const {})
      .withUncheckedFrom(_uncheckedFrom[chat.topic])
      .withUnsent(unsent: _unsent.contains(chat.topic));

  /// Keeps `ChatSummary.hasUnsent`, as far as it decides whether a chat
  /// shows.
  void _onOutbox(
    ChatSession session,
    OutboxEvent event,
    BuildLifetime lifetime,
  ) {
    final topic = event.topic;
    switch (event) {
      case OutgoingChanged():
        if (!(state.byTopic[topic]?.isListed ?? false) && _unsent.add(topic)) {
          state = state.update(topic, (chat) => chat.withUnsent(unsent: true));
        }
      case OutgoingSent() || OutgoingDiscarded():
        if (_unsent.contains(topic)) {
          unawaited(_reloadUnsent(session, topic, lifetime));
        }
      case UploadProgress() || CompressProgress():
        break;
    }
  }

  Future<void> _reloadUnsent(
    ChatSession session,
    String topic,
    BuildLifetime lifetime,
  ) async {
    final waiting = await session.storedOutgoing(topic);
    if (lifetime.isActive && waiting.isEmpty && _unsent.remove(topic)) {
      state = state.update(topic, (chat) => chat.withUnsent(unsent: false));
    }
  }

  /// The server announced messages up to [lastSeq] in [topic]: the unread
  /// count waits until the cache tells which of them count. A chat the list
  /// doesn't show yet doesn't wait.
  void _awaitCheck(
    ChatSession session,
    String topic,
    int lastSeq,
    BuildLifetime lifetime,
  ) {
    final shown = state.byTopic[topic];
    if (shown == null ||
        lastSeq <= shown.lastSeq ||
        _uncheckedFrom.containsKey(topic)) {
      return;
    }
    final from = _uncheckedFrom[topic] = shown.lastSeq + 1;
    state = state.update(topic, (chat) => chat.withUncheckedFrom(from));
    _checkTimers[topic] = Timer(unreadCheckTimeout, () {
      _checked(topic);
      state = state.update(topic, (chat) => chat.withUncheckedFrom(null));
    });
    // A push may have brought them already.
    _queueUncounted(session, topic, lifetime);
  }

  void _checked(String topic) {
    _uncheckedFrom.remove(topic);
    _checkTimers.remove(topic)?.cancel();
  }

  void _queueUncounted(
    ChatSession session,
    String topic,
    BuildLifetime lifetime,
  ) {
    if (_changed.isEmpty) {
      scheduleMicrotask(() => unawaited(_reloadUncounted(session, lifetime)));
    }
    _changed.add(topic);
  }

  Future<void> _reloadUncounted(
    ChatSession session,
    BuildLifetime lifetime,
  ) async {
    final topics = Set.of(_changed);
    _changed.clear();
    try {
      final updates = <String, Set<int>>{
        for (final topic in topics)
          ...await session.storedUncountedSeqs(topic: topic),
      };
      final latest = <String, LatestMessage>{
        for (final topic in topics)
          if (_uncheckedFrom.containsKey(topic))
            ...await session.storedLatestMessages(topic: topic),
      };
      if (lifetime.isActive) {
        for (final topic in topics) {
          final lastSeq = state.byTopic[topic]?.lastSeq ?? 0;
          if (latest[topic] case final end? when end.newestSeq >= lastSeq) {
            _checked(topic);
          }
          _setUncounted(topic, updates[topic] ?? const {});
        }
      }
    } on Object {
      // The count stays as it is until the next change.
    }
  }

  void _setUncounted(String topic, Set<int> seqs) {
    _uncounted[topic] = seqs;
    state = state.update(
      topic,
      (chat) =>
          chat.withUncounted(seqs).withUncheckedFrom(_uncheckedFrom[topic]),
    );
  }

  void _onPresence(
    ChatSession session,
    PresMessage presence, {
    required String me,
  }) {
    final topic = presence.source;
    if (topic == null) {
      return;
    }
    switch ((presence.event, presence.seq)) {
      case (PresenceEvent.message || PresenceEvent.access, _)
          when !state.contains(topic):
        // A chat this list has not seen yet: someone started it, or added
        // the user to it (`acs`, which carries no seq).
        unawaited(_fetchChat(session, topic, _lifetime));
      case (PresenceEvent.message, final seq?):
        if (presence.actor != me) {
          _awaitCheck(session, topic, seq, _lifetime);
        }
        state = state.update(topic, (chat) {
          final updated = chat.withMessage(seq, DateTime.now());
          // Sent by the user from another device.
          return presence.actor == me ? updated.withRead(seq) : updated;
        });
      case (PresenceEvent.read, final seq?):
        // Read on another of the user's devices.
        markRead(topic, seq);
      case (PresenceEvent.gone, _):
        // Deleted, or the user left or was removed, maybe elsewhere. A
        // group stays to be read. What becomes of a direct chat the session
        // finds out (`ChatSession.endedChats`).
        if (TopicKind.of(topic) == TopicKind.group) {
          state = state.update(topic, (chat) => chat.asFormer());
        }
      case (PresenceEvent.online || PresenceEvent.offline, _):
        state = state.update(
          topic,
          (chat) => presence.event == PresenceEvent.online
              ? chat.withOnline(online: true)
              // `off` comes a few seconds late; close enough for last seen.
              : chat.withOnline(online: false, lastSeen: DateTime.now()),
        );
      case (PresenceEvent.updated, _):
        // The peer changed their profile: name, photo, or whether they
        // hide their presence.
        unawaited(_fetchChat(session, topic, _lifetime));
      case (PresenceEvent.access, _):
        // The user's access changed, maybe muted on another device: `acs`
        // doesn't say how, so the chat is fetched.
        unawaited(_fetchChat(session, topic, _lifetime));
      case _:
        break;
    }
  }

  void _onMessage(
    ChatSession session,
    DataMessage message, {
    required String me,
  }) {
    if (message.from case final from? when from != me) {
      session.markReceived(message.topic, message.seq);
    }
    final uncounted = uncountedBy(message.seq, message.head);
    if (uncounted.isNotEmpty) {
      _setUncounted(message.topic, {
        ...?_uncounted[message.topic],
        ...uncounted,
      });
    }
    state = state.update(message.topic, (chat) {
      final updated = chat.withMessage(message.seq, message.time);
      return message.from == me ? updated.withRead(message.seq) : updated;
    });
  }
}

/// One chat of the list. List tiles watch single fields of it.
@riverpod
ChatSummary? chatSummary(Ref ref, String topic) =>
    ref.watch(chatListControllerProvider.select((list) => list.byTopic[topic]));
