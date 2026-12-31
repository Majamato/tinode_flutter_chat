import 'dart:math';

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/domain/chat_message.dart';
import 'package:tinode_flutter_chat/src/chats/domain/load_status.dart';
import 'package:tinode_flutter_chat/src/chats/domain/message_reveal.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outgoing_message.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

/// The longest pause between two messages of one run.
const runGap = Duration(minutes: 5);

/// The messages of one open chat, by seq, plus loading flags.
///
/// History pages, live messages and publish acks all merge through
/// [withMessages], which dedups by seq. Updates return `this` when nothing
/// changed and keep the same [seqs] instance unless a seq was added, so the
/// message list only rebuilds when a bubble appears.
///
/// A message that updates another (`replace`, as the server does for calls)
/// changes that bubble instead of adding one. If its target is not loaded
/// yet, it waits in [pending] until the target arrives with an older page.
///
/// Messages still in the outbox have no seq yet: they are [outgoingIds],
/// shown after the numbered ones until the server numbers them. Edits in the
/// outbox are none of these: the message each one edits shows it, see
/// [editOf].
@immutable
final class ChatState {
  const ChatState.loading()
    : status = LoadStatus.loading,
      failure = null,
      bySeq = const {},
      seqs = const [],
      pending = const {},
      firstSeq = null,
      lastSeq = null,
      hasOlder = false,
      loadingOlder = false,
      outgoingIds = const [],
      outgoingById = const {},
      reveal = null;

  const ChatState._({
    required this.status,
    required this.failure,
    required this.bySeq,
    required this.seqs,
    required this.pending,
    required this.firstSeq,
    required this.lastSeq,
    required this.hasOlder,
    required this.loadingOlder,
    required this.outgoingIds,
    required this.outgoingById,
    required this.reveal,
  });

  final LoadStatus status;

  /// Why the first load failed; set when [status] is [LoadStatus.failed].
  final ChatFailure? failure;
  final Map<int, ChatMessage> bySeq;

  /// Every seq in [bySeq], ascending.
  final List<int> seqs;

  /// The newest update of each message that is not loaded yet, by the seq
  /// of that message.
  final Map<int, ChatMessage> pending;

  /// The lowest and highest seq seen, updates included: the bounds for
  /// fetching older and newer messages.
  final int? firstSeq;
  final int? lastSeq;

  /// The server may have messages before [firstSeq].
  final bool hasOlder;
  final bool loadingOlder;

  /// The client IDs of the messages in the outbox, oldest first. The same
  /// instance until one is added or removed.
  final List<String> outgoingIds;

  /// Everything of this chat in the outbox, edits included, oldest first.
  final Map<String, OutgoingMessage> outgoingById;

  /// The message the user asked to see, if any.
  final MessageReveal? reveal;

  /// The newest edit of message [seq] still in the outbox, if any.
  OutgoingMessage? editOf(int seq) =>
      outgoingById.values.lastWhereOrNull((m) => m.replaces == seq);

  ChatState withMessages(Iterable<ChatMessage> messages) {
    Map<int, ChatMessage>? bySeq;
    Map<int, ChatMessage>? pending;
    var added = false;
    var first = firstSeq;
    var last = lastSeq;
    for (final message in messages) {
      first = min(first ?? message.seq, message.seq);
      last = max(last ?? message.seq, message.seq);

      if (message.replaces case final target?) {
        if ((bySeq ?? this.bySeq)[target] case final current?) {
          final updated = current.updatedBy(message);
          if (updated != current) {
            (bySeq ??= Map.of(this.bySeq))[target] = updated;
          }
        } else if (message.seq >
            ((pending ?? this.pending)[target]?.seq ?? 0)) {
          (pending ??= Map.of(this.pending))[target] = message;
        }
        continue;
      }

      var incoming = message;
      if ((pending ?? this.pending)[message.seq] case final update?) {
        incoming = message.updatedBy(update);
        (pending ??= Map.of(this.pending)).remove(message.seq);
      }
      final existing = (bySeq ?? this.bySeq)[message.seq];
      // A plain copy of an updated message, e.g. from a later history
      // fetch, must not undo the update.
      if (existing == incoming ||
          (existing != null && existing.revision > incoming.revision)) {
        continue;
      }
      (bySeq ??= Map.of(this.bySeq))[message.seq] = incoming;
      added |= existing == null;
    }
    // A numbered copy of an outbox message replaces it, whether the
    // server's echo or the outbox's own ack came first.
    final sent = {
      for (final message in messages)
        if (outgoingById.containsKey(message.clientId)) message.clientId!,
    };
    if (bySeq == null &&
        pending == null &&
        sent.isEmpty &&
        first == firstSeq &&
        last == lastSeq) {
      return this;
    }
    return _withoutOutgoing(sent)._copy(
      bySeq: bySeq == null ? null : Map.unmodifiable(bySeq),
      seqs: added ? List.unmodifiable(bySeq!.keys.sorted(_ascending)) : seqs,
      pending: pending == null ? null : Map.unmodifiable(pending),
      firstSeq: first,
      lastSeq: last,
    );
  }

  /// Adds an outbox message, or updates its status.
  ChatState withOutgoing(OutgoingMessage message) {
    final id = message.clientId;
    if (outgoingById[id] == message) {
      return this;
    }
    return _copy(
      outgoingIds: message.replaces != null || outgoingById.containsKey(id)
          ? outgoingIds
          : List.unmodifiable([...outgoingIds, id]),
      outgoingById: Map.unmodifiable({...outgoingById, id: message}),
    );
  }

  /// Drops an outbox message, e.g. one the user discarded.
  ChatState withoutOutgoing(String clientId) => _withoutOutgoing({clientId});

  /// Drops the messages in [ranges], e.g. deleted ones. The seq bounds stay,
  /// so catching up and paging go on from where they were.
  ChatState withoutSeqs(Iterable<SeqRange> ranges) {
    bool deleted(int seq) => ranges.any((r) => r.contains(seq));
    if (!seqs.any(deleted) && !pending.keys.any(deleted)) {
      return this;
    }
    return _copy(
      bySeq: Map.unmodifiable({
        for (final MapEntry(:key, :value) in bySeq.entries)
          if (!deleted(key)) key: value,
      }),
      seqs: List.unmodifiable(seqs.where((seq) => !deleted(seq))),
      pending: Map.unmodifiable({
        for (final MapEntry(:key, :value) in pending.entries)
          if (!deleted(key)) key: value,
      }),
    );
  }

  /// Starts over from [messages], keeping the outbox and the reveal: after
  /// a gap too wide to fill at once, older pages load from there.
  ChatState restartedWith(Iterable<ChatMessage> messages) {
    var restarted = const ChatState.loading();
    for (final message in outgoingById.values) {
      restarted = restarted.withOutgoing(message);
    }
    return restarted
        .withMessages(messages)
        ._copy(status: status)
        .withReveal(reveal);
  }

  /// Asks for a message to be shown, or with null, stops showing it.
  ChatState withReveal(MessageReveal? reveal) => reveal == this.reveal
      ? this
      : ChatState._(
          status: status,
          failure: failure,
          bySeq: bySeq,
          seqs: seqs,
          pending: pending,
          firstSeq: firstSeq,
          lastSeq: lastSeq,
          hasOlder: hasOlder,
          loadingOlder: loadingOlder,
          outgoingIds: outgoingIds,
          outgoingById: outgoingById,
          reveal: reveal,
        );

  ChatState _withoutOutgoing(Set<String> ids) {
    if (!ids.any(outgoingById.containsKey)) {
      return this;
    }
    return _copy(
      outgoingIds: outgoingIds.any(ids.contains)
          ? List.unmodifiable(outgoingIds.where((id) => !ids.contains(id)))
          : outgoingIds,
      outgoingById: Map.unmodifiable({
        for (final MapEntry(:key, :value) in outgoingById.entries)
          if (!ids.contains(key)) key: value,
      }),
    );
  }

  /// Message [seq] is the first of a **run**: messages from one sender in
  /// a row, each within [runGap] of the one before. Its bubble names the
  /// sender.
  bool startsRun(int seq) {
    final index = binarySearch(seqs, seq);
    if (index < 0) {
      return false;
    }
    return index == 0 || !_sameRun(bySeq[seqs[index - 1]]!, bySeq[seq]!);
  }

  /// Message [seq] is the last of a run. Its bubble shows the sender's
  /// avatar, and its tail. The user's newest numbered message continues
  /// into the outbox.
  bool endsRun(int seq) {
    final index = binarySearch(seqs, seq);
    if (index < 0) {
      return false;
    }
    if (index < seqs.length - 1) {
      return !_sameRun(bySeq[seq]!, bySeq[seqs[index + 1]]!);
    }
    final message = bySeq[seq]!;
    return outgoingIds.isEmpty ||
        !message.isOwn ||
        !_closeEnough(message.time, outgoingById[outgoingIds.first]!.createdAt);
  }

  /// Message [seq] is the first of its day, or the oldest loaded: a date
  /// shows above it.
  bool startsDay(int seq) {
    final index = binarySearch(seqs, seq);
    if (index < 0) {
      return false;
    }
    return index == 0 ||
        !_sameDay(bySeq[seqs[index - 1]]!.time, bySeq[seq]!.time);
  }

  /// The outbox message [clientId] starts a run of the user's messages.
  bool outgoingStartsRun(String clientId) {
    final index = outgoingIds.indexOf(clientId);
    if (index < 0) {
      return false;
    }
    final time = outgoingById[clientId]!.createdAt;
    if (index > 0) {
      return !_closeEnough(
        outgoingById[outgoingIds[index - 1]]!.createdAt,
        time,
      );
    }
    final newest = seqs.isEmpty ? null : bySeq[seqs.last];
    return newest == null || !newest.isOwn || !_closeEnough(newest.time, time);
  }

  /// The outbox message [clientId] ends a run of the user's messages.
  bool outgoingEndsRun(String clientId) {
    final index = outgoingIds.indexOf(clientId);
    if (index < 0) {
      return false;
    }
    return index == outgoingIds.length - 1 ||
        !_closeEnough(
          outgoingById[clientId]!.createdAt,
          outgoingById[outgoingIds[index + 1]]!.createdAt,
        );
  }

  /// The outbox message [clientId] is the first of its day.
  bool outgoingStartsDay(String clientId) {
    final index = outgoingIds.indexOf(clientId);
    if (index < 0) {
      return false;
    }
    final time = outgoingById[clientId]!.createdAt;
    final before = index > 0
        ? outgoingById[outgoingIds[index - 1]]!.createdAt
        : seqs.isEmpty
        ? null
        : bySeq[seqs.last]!.time;
    return before == null || !_sameDay(before, time);
  }

  static bool _sameRun(ChatMessage earlier, ChatMessage later) =>
      earlier.from == later.from && _closeEnough(earlier.time, later.time);

  static bool _closeEnough(DateTime earlier, DateTime later) =>
      later.difference(earlier) <= runGap;

  static bool _sameDay(DateTime a, DateTime b) {
    final (x, y) = (a.toLocal(), b.toLocal());
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }

  ChatState ready({required bool hasOlder}) =>
      _copy(status: LoadStatus.ready, hasOlder: hasOlder);

  ChatState failed(ChatFailure failure) =>
      _copy(status: LoadStatus.failed, failure: failure);

  ChatState withLoadingOlder({required bool loading, bool? hasOlder}) =>
      loading == loadingOlder && (hasOlder ?? this.hasOlder) == this.hasOlder
      ? this
      : _copy(loadingOlder: loading, hasOlder: hasOlder);

  static int _ascending(int a, int b) => a.compareTo(b);

  ChatState _copy({
    LoadStatus? status,
    ChatFailure? failure,
    Map<int, ChatMessage>? bySeq,
    List<int>? seqs,
    Map<int, ChatMessage>? pending,
    int? firstSeq,
    int? lastSeq,
    bool? hasOlder,
    bool? loadingOlder,
    List<String>? outgoingIds,
    Map<String, OutgoingMessage>? outgoingById,
  }) => ChatState._(
    status: status ?? this.status,
    failure: failure ?? this.failure,
    bySeq: bySeq ?? this.bySeq,
    seqs: seqs ?? this.seqs,
    pending: pending ?? this.pending,
    firstSeq: firstSeq ?? this.firstSeq,
    lastSeq: lastSeq ?? this.lastSeq,
    hasOlder: hasOlder ?? this.hasOlder,
    loadingOlder: loadingOlder ?? this.loadingOlder,
    outgoingIds: outgoingIds ?? this.outgoingIds,
    outgoingById: outgoingById ?? this.outgoingById,
    reveal: reveal,
  );
}
