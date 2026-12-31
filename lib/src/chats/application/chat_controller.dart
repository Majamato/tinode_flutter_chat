import 'dart:async';
import 'dart:math';

import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_list_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/chat_members_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/message_sound_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/read_chats.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_message.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_state.dart';
import 'package:tinode_flutter_chat/src/chats/domain/load_status.dart';
import 'package:tinode_flutter_chat/src/chats/domain/message_reveal.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_session.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outbox_event.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outgoing_message.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/session/application/background_policy.dart';
import 'package:tinode_flutter_chat/src/session/application/session_inputs.dart';
import 'package:tinode_flutter_chat/src/shared/application/build_lifetime.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

part 'chat_controller.g.dart';

/// Messages fetched per history request.
const historyPageSize = 32;

/// How long a revealed message stays highlighted.
const revealHighlight = Duration(seconds: 2);

/// How far back from the oldest loaded message a reveal loads at most.
const maxRevealSpan = 3000;

/// Read markers for live messages reach the server at most this often: a
/// burst sends one marker, for the newest.
const readMarkerInterval = Duration(seconds: 1);

/// One open chat: shows what the cache holds, attaches to the topic,
/// catches up with the server, merges live messages and the outbox, and
/// marks what the user sees as read, once the app is on screen. Each attach
/// also syncs the chat's members. Detaches when the chat screen closes.
///
/// A group the user is no longer in, or a direct chat whose other user
/// deleted their account (`ChatSummary.isFormer`), shows what the cache
/// holds.
@riverpod
class ChatController extends _$ChatController {
  late ChatSession _session;
  late String _me;
  late BuildLifetime _lifetime;
  var _lastMarkedRead = 0;

  /// The newest message that arrived while the app was hidden, so not read
  /// yet.
  int? _unseen;

  /// While open, a live message's read marker went out less than
  /// [readMarkerInterval] ago: the next live one waits for it to close, as
  /// [_readPending].
  Timer? _readWindow;
  int? _readPending;
  Timer? _revealTimer;
  var _revealing = false;

  /// The last [loadOlder] got nothing, e.g. for lack of a link: the next
  /// sync asks again.
  var _olderMissed = false;

  @override
  ChatState build(String topic) {
    final lifetime = _lifetime = BuildLifetime(ref);
    final session = ref.watch(activeSessionProvider);
    final me = ref.watch(currentUserIdProvider);

    if (session == null || me == null) {
      return const ChatState.loading().failed(ChatFailure.connectionLost);
    }

    _session = session;
    _me = me;
    _lastMarkedRead = 0;
    _unseen = null;
    _readPending = null;
    _revealing = false;
    _olderMissed = false;
    final link = _Link();
    // Alive as long as the chat: the members sync once attached, and
    // messages that arrive sound.
    ref
      ..listen(chatMembersControllerProvider(topic), (_, _) {})
      ..listen(messageSoundControllerProvider(topic), (_, _) {})
      ..listen(backgroundPolicyProvider, (_, shown) {
        if (!shown) {
          return;
        }
        ref.read(readChatsProvider.notifier).opened(topic);
        unawaited(_takeStored(lifetime));
        if (_unseen case final seq?) {
          _markRead(seq);
        }
      })
      ..listen(chatSummaryProvider(topic).select((chat) => chat?.isFormer), (
        was,
        former,
      ) {
        // Null once the user deleted it here: attaching would join it.
        if ((was ?? false) && former == false) {
          // In the group again.
          _sync(lifetime, link);
        } else if ((former ?? false) && link.attached) {
          link.attached = false;
          unawaited(session.detach(topic).then((_) {}, onError: (_) {}));
        }
      });

    final subscriptions = [
      session.messages.where((m) => m.topic == topic).listen(_onLive),
      session.outbox.where((e) => e.topic == topic).listen(_onOutbox),
      session.deletions.where((d) => d.topic == topic).listen(_onDeletion),
      session.endedChats
          .where((end) => end.topic == topic && end.kept == null)
          .listen((_) => state = state.failed(ChatFailure.gone)),
      session.statusChanges
          .where((s) => s is Connected)
          .listen((_) => _sync(lifetime, link)),
    ];
    ref.onDispose(() {
      _revealTimer?.cancel();
      _readWindow?.cancel();
      _readWindow = null;
      if (_readPending case final seq?) {
        // While still attached.
        session.markRead(topic, seq);
      }
      for (final subscription in subscriptions) {
        unawaited(subscription.cancel());
      }
      if (link.attached) {
        unawaited(session.detach(topic).then((_) {}, onError: (_) {}));
      }
    });
    unawaited(_load(lifetime, link));
    return const ChatState.loading();
  }

  /// Loads the page before the oldest loaded message: from the cache, or
  /// from the server for what it lacks. If that gives nothing, e.g. while
  /// offline, it runs again once the chat is up to date with the server.
  Future<void> loadOlder() async {
    final before = state.firstSeq;
    if (!state.hasOlder || state.loadingOlder || before == null) {
      return;
    }

    final lifetime = _lifetime;
    bool isStale() => !lifetime.isActive || _startedOverSince(before);

    _olderMissed = false;
    state = state.withLoadingOlder(loading: true);
    try {
      final page = await _session.olderPage(
        topic,
        before: before,
        limit: historyPageSize,
      );
      if (isStale()) {
        return;
      }
      _olderMissed = page.messages.isEmpty && !page.reachedStart;
      state = state
          .withMessages(page.messages.map(_toMessage))
          .withLoadingOlder(loading: false, hasOlder: !page.reachedStart);
    } on Object {
      if (!isStale()) {
        _olderMissed = true;
        state = state.withLoadingOlder(loading: false);
      }
    }
  }

  /// Shows message [seq]: loads the messages back to it if needed, then
  /// marks it [RevealStatus.shown] for [revealHighlight], or
  /// [RevealStatus.unavailable] when it can't be had. Waits for the chat to
  /// load first.
  Future<void> reveal(int seq) async {
    _revealTimer?.cancel();
    state = state.withReveal(MessageReveal(seq));
    await _continueReveal();
  }

  /// Loads the chat again, e.g. after a failure.
  void reload() => ref.invalidateSelf();

  /// Deletes the messages [seqs], for this user or for everyone.
  Future<void> delete(Set<int> seqs, {required bool forEveryone}) =>
      _session.delete(topic, _ranges(seqs), forEveryone: forEveryone);

  /// Queues a failed message again.
  Future<void> retry(String clientId) => _session.retry(clientId);

  /// Drops a message that was not sent.
  Future<void> discard(String clientId) => _session.discard(clientId);

  Future<void> _load(BuildLifetime lifetime, _Link link) async {
    try {
      final stored = await _session.storedPage(topic, limit: historyPageSize);
      final outgoing = await _session.storedOutgoing(topic);
      if (!lifetime.isActive) {
        return;
      }
      if (ref.read(backgroundPolicyProvider)) {
        ref.read(readChatsProvider.notifier).opened(topic);
      }
      if (stored.messages.isNotEmpty || outgoing.isNotEmpty) {
        state = outgoing
            .fold(state, (chat, message) => chat.withOutgoing(message))
            .withMessages(stored.messages.map(_toMessage))
            .ready(hasOlder: !stored.reachedStart);
        _markLastRead();
        unawaited(_continueReveal());
      }
    } on Object {
      // The cache is a convenience: the server fills the chat instead.
    }
    if (lifetime.isActive) {
      _sync(lifetime, link);
    }
  }

  /// Brings the chat up to date with the server: one run at a time, and
  /// one more when asked during a run.
  void _sync(BuildLifetime lifetime, _Link link) {
    if (link.syncing) {
      link.syncAgain = true;
      return;
    }
    link.syncing = true;
    unawaited(() async {
      try {
        do {
          link.syncAgain = false;
          await _syncOnce(lifetime, link);
        } while (link.syncAgain && lifetime.isActive);
      } finally {
        link.syncing = false;
      }
    }());
  }

  /// Attaches if needed, then fetches the newest page, or what arrived
  /// after the cached messages. Offline, a chat shown from the cache stays
  /// as it is until the next connect.
  Future<void> _syncOnce(BuildLifetime lifetime, _Link link) async {
    try {
      if (!link.attached) {
        await _session.attach(topic);
        if (!lifetime.isActive) {
          unawaited(_session.detach(topic).then((_) {}, onError: (_) {}));
          return;
        }
        link.attached = true;
        // A chat the user just started, e.g. with someone they found: the
        // server sends its creator no presence for it.
        if (!ref.read(chatListControllerProvider).contains(topic)) {
          ref.read(chatListControllerProvider.notifier).refreshChat(topic);
        }
        unawaited(_refreshLastSeen(lifetime));
      }
      // After the first attach, and after each reconnect, which attaches
      // again: members' counters may have moved meanwhile.
      unawaited(ref.read(chatMembersControllerProvider(topic).notifier).sync());

      if (state.status != LoadStatus.ready || state.lastSeq == null) {
        final page = await _session.history(topic, limit: historyPageSize);
        if (!lifetime.isActive) {
          return;
        }
        state = state
            .withMessages(page.map(_toMessage))
            .ready(hasOlder: _hasOlder(page));
      } else {
        await _takeStored(lifetime);
        if (!lifetime.isActive) {
          return;
        }
        final caughtUp = await _session.catchUp(topic, limit: historyPageSize);
        if (!lifetime.isActive) {
          return;
        }
        final messages = caughtUp.messages.map(_toMessage);
        state = caughtUp.gap
            // Too much arrived to show at once: start over from the newest
            // page; older ones load from there, cached or not.
            ? _restartedWith(
                messages,
                hasOlder: _startsAfterFirst(caughtUp.messages),
              )
            : state.withMessages(messages);
      }
      _markCaughtUp();
      unawaited(_continueReveal());
      if (_olderMissed) {
        unawaited(loadOlder());
      }
    } on FormerChatException {
      if (lifetime.isActive && state.status != LoadStatus.ready) {
        state = state.ready(hasOlder: false);
      }
    } on Object catch (e) {
      if (lifetime.isActive && state.status != LoadStatus.ready) {
        state = state.failed(ChatFailure.of(e));
      }
    }
  }

  /// Shows the messages the cache got while the link was down, from a push:
  /// [ChatSession.catchUp] starts after them.
  Future<void> _takeStored(BuildLifetime lifetime) async {
    final stored = await _session.storedPage(topic, limit: historyPageSize);
    final last = state.lastSeq;
    final newest = stored.messages.lastOrNull?.seq;
    if (!lifetime.isActive ||
        state.status != LoadStatus.ready ||
        last == null ||
        newest == null ||
        newest <= last) {
      return;
    }
    final messages = stored.messages.map(_toMessage);
    state = stored.messages.first.seq > last + 1
        ? _restartedWith(messages, hasOlder: !stored.reachedStart)
        : state.withMessages(messages);
    _markLastRead();
  }

  /// The chat started over from [messages], with nothing missed before them
  /// yet.
  ChatState _restartedWith(
    Iterable<ChatMessage> messages, {
    required bool hasOlder,
  }) {
    _olderMissed = false;
    return state.restartedWith(messages).ready(hasOlder: hasOlder);
  }

  /// The chat started over from a newer page since [first] was its first
  /// message: a page from before [first] would hide the messages between the
  /// two.
  bool _startedOverSince(int first) {
    final now = state.firstSeq;
    return now == null || now > first;
  }

  /// Takes the peer's last seen from the direct chat's description: the
  /// list's may be older, since a sync "if modified since" leaves it out.
  /// Nothing is asked while the host turns presence off.
  Future<void> _refreshLastSeen(BuildLifetime lifetime) async {
    if (TopicKind.of(topic) != TopicKind.direct ||
        !ref.read(tinodeChatFeaturesProvider).presence) {
      return;
    }
    try {
      final seen = (await _session.description(topic))?.seen?.when;
      if (seen != null && lifetime.isActive) {
        ref.read(chatListControllerProvider.notifier).markSeen(topic, seen);
      }
    } on Object {
      // Last seen is a nicety: the list's stays.
    }
  }

  /// Goes on with a reveal once the chat is ready: loads back to its
  /// message, then says whether it is there.
  Future<void> _continueReveal() async {
    final reveal = state.reveal;
    if (_revealing ||
        reveal == null ||
        reveal.status != RevealStatus.loading ||
        state.status != LoadStatus.ready) {
      return;
    }
    final seq = reveal.seq;
    final lifetime = _lifetime;
    _revealing = true;
    try {
      // Again from its new first message each time the chat starts over
      // meanwhile, unless another message was asked for.
      while (state.reveal == reveal) {
        final first = state.firstSeq;
        if (state.bySeq.containsKey(seq) ||
            first == null ||
            seq >= first ||
            !state.hasOlder ||
            first - seq > maxRevealSpan) {
          break;
        }
        final page = await _session.olderPage(
          topic,
          before: first,
          limit: first - seq + historyPageSize,
        );
        if (!lifetime.isActive) {
          return;
        }
        if (_startedOverSince(first)) {
          continue;
        }
        state = state
            .withMessages(page.messages.map(_toMessage))
            .withLoadingOlder(
              loading: state.loadingOlder,
              hasOlder: !page.reachedStart,
            );
        break;
      }
    } on Object {
      // Not loaded: it shows as unavailable.
    } finally {
      _revealing = false;
    }
    if (!lifetime.isActive) {
      return;
    }
    if (state.reveal != reveal) {
      // Another message was asked for meanwhile.
      return _continueReveal();
    }
    state = state.withReveal(
      MessageReveal(
        seq,
        status: state.bySeq.containsKey(seq)
            ? RevealStatus.shown
            : RevealStatus.unavailable,
      ),
    );
    _revealTimer = Timer(revealHighlight, () {
      if (state.reveal?.seq == seq) {
        state = state.withReveal(null);
      }
    });
  }

  void _onLive(DataMessage message) {
    state = state.withMessages([_toMessage(message)]);
    _markRead(message.seq, live: true);
  }

  void _onOutbox(OutboxEvent event) {
    switch (event) {
      case OutgoingChanged(:final message):
        state = state.withOutgoing(message);
      case OutgoingSent(:final clientId, :final message):
        state = state.withoutOutgoing(clientId).withMessages([
          _toMessage(message),
        ]);
        _markRead(message.seq, live: true);
      case OutgoingDiscarded(:final clientId):
        state = state.withoutOutgoing(clientId);
      case UploadProgress() || CompressProgress():
        // Only the bubble's progress overlay follows them.
        break;
    }
  }

  void _onDeletion(TopicDeletion deletion) {
    if (deletion.restored) {
      // A deletion of this user's failed: the messages are back.
      return reload();
    }
    state = state.withoutSeqs(deletion.ranges);
  }

  void _markLastRead() {
    if (state.lastSeq case final seq?) {
      _markRead(seq);
    }
  }

  /// After a fetch from the server, no message exists past the last one
  /// loaded: any seq up to the chat's last seq was deleted, and would count
  /// as unread for good.
  void _markCaughtUp() {
    final listed =
        ref.read(chatListControllerProvider).byTopic[topic]?.lastSeq ?? 0;
    _markRead(max(state.lastSeq ?? 0, listed));
  }

  /// Marks [topic] read up to [seq]: in the list at once, and on the
  /// server at once too, unless [live] messages already sent one less than
  /// [readMarkerInterval] ago. While the app is hidden nobody reads it: it
  /// waits until the app is shown.
  void _markRead(int seq, {bool live = false}) {
    if (seq <= _lastMarkedRead) {
      return;
    }
    if (!ref.read(backgroundPolicyProvider)) {
      _unseen = max(_unseen ?? 0, seq);
      return;
    }
    _unseen = null;
    _lastMarkedRead = seq;
    ref.read(chatListControllerProvider.notifier).markRead(topic, seq);
    if (!live) {
      _readPending = null;
      _session.markRead(topic, seq);
    } else if (_readWindow == null) {
      _sendLiveRead(seq);
    } else {
      _readPending = seq;
    }
  }

  void _sendLiveRead(int seq) {
    _session.markRead(topic, seq);
    _readWindow = Timer(readMarkerInterval, _closeReadWindow);
  }

  void _closeReadWindow() {
    _readWindow = null;
    if (_readPending case final pending?) {
      _readPending = null;
      _sendLiveRead(pending);
    }
  }

  ChatMessage _toMessage(DataMessage message) =>
      ChatMessage.fromData(message, me: _me);

  static bool _hasOlder(List<DataMessage> page) =>
      page.length >= historyPageSize && page.first.seq > 1;

  static bool _startsAfterFirst(List<DataMessage> page) =>
      page.isNotEmpty && page.first.seq > 1;

  /// [seqs] as ranges, neighbours joined.
  static List<SeqRange> _ranges(Set<int> seqs) {
    final sorted = seqs.toList()..sort();
    final ranges = <SeqRange>[];
    for (final seq in sorted) {
      if (ranges.lastOrNull case final last? when last.high == seq) {
        ranges.last = SeqRange(last.low, seq + 1);
      } else {
        ranges.add(SeqRange.single(seq));
      }
    }
    return ranges;
  }
}

/// One build's hold on the topic and its sync runs.
final class _Link {
  bool attached = false;
  bool syncing = false;
  bool syncAgain = false;
}

/// One message of an open chat. Each bubble watches its own.
@riverpod
ChatMessage? chatMessage(Ref ref, String topic, int seq) =>
    ref.watch(chatControllerProvider(topic).select((chat) => chat.bySeq[seq]));

/// Whether the bubble of message [seq] is highlighted, as the message the
/// user asked to see.
@riverpod
bool messageRevealed(Ref ref, String topic, int seq) => ref.watch(
  chatControllerProvider(
    topic,
  ).select((chat) => chat.reveal?.highlights(seq) ?? false),
);

/// One message of an open chat that waits in the outbox.
@riverpod
OutgoingMessage? outgoingMessage(Ref ref, String topic, String clientId) =>
    ref.watch(
      chatControllerProvider(
        topic,
      ).select((chat) => chat.outgoingById[clientId]),
    );

/// The newest edit of message [seq] that waits in the outbox.
@riverpod
OutgoingMessage? messageEdit(Ref ref, String topic, int seq) =>
    ref.watch(chatControllerProvider(topic).select((chat) => chat.editOf(seq)));
