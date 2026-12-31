import 'dart:math';

import 'package:tinode_dart_client/tinode_dart_client.dart';

/// [stored] updated by [patch], a chat from a `get sub` with "if modified
/// since": a `public` or `private` left out is unchanged, and counters never
/// move back. A group that comes with the user's access, or a chat by itself
/// ([member]), is theirs again if it was lost. A direct chat lost with the
/// other user's account stays so in a list, which goes on naming it with
/// the user's access.
Subscription mergeChat(
  Subscription stored,
  Subscription patch, {
  bool member = false,
}) {
  if (!member &&
      stored.deleted != null &&
      TopicKind.of(stored.topic!) == TopicKind.direct) {
    return stored;
  }
  return Subscription(
    topic: patch.topic ?? stored.topic,
    userId: patch.userId ?? stored.userId,
    updated: _later(stored.updated, patch.updated),
    deleted: member || patch.access != null ? null : stored.deleted,
    lastMessageAt: _later(stored.lastMessageAt, patch.lastMessageAt),
    access: patch.access ?? stored.access,
    online: patch.online,
    lastSeq: max(stored.lastSeq, patch.lastSeq),
    read: max(stored.read, patch.read),
    received: max(stored.received, patch.received),
    lastDeleteId: max(stored.lastDeleteId, patch.lastDeleteId),
    public: patch.public ?? stored.public,
    private: patch.private ?? stored.private,
    seen: patch.seen ?? stored.seen,
  );
}

/// [chat], a group the user is no longer in, or a direct chat whose other
/// user deleted their account: since [at] when the server said so in a
/// list. Live it doesn't say when; the chat's own newest time stands in, so
/// that [chatListWatermark] stays the server's. With [allRead] nothing of
/// it counts as unread.
Subscription loseChat(
  Subscription chat, {
  DateTime? at,
  bool allRead = false,
}) => Subscription(
  topic: chat.topic,
  userId: chat.userId,
  updated: chat.updated,
  deleted:
      _later(chat.deleted, at) ??
      _later(chat.updated, chat.lastMessageAt) ??
      DateTime.utc(1970),
  lastMessageAt: chat.lastMessageAt,
  access: chat.access,
  lastSeq: chat.lastSeq,
  read: allRead ? max(chat.read, chat.lastSeq) : chat.read,
  received: chat.received,
  lastDeleteId: chat.lastDeleteId,
  public: chat.public,
  private: chat.private,
);

/// [chat] with news that arrived live: a new message, a read or received
/// marker, a deletion, or the peer going offline at [seen]. Also raises a
/// member's counters. Nothing moves back.
Subscription advanceChat(
  Subscription chat, {
  int? lastSeq,
  int? read,
  int? received,
  int? lastDeleteId,
  DateTime? lastMessageAt,
  DateTime? seen,
}) => Subscription(
  topic: chat.topic,
  userId: chat.userId,
  updated: chat.updated,
  deleted: chat.deleted,
  lastMessageAt: _later(chat.lastMessageAt, lastMessageAt),
  access: chat.access,
  online: chat.online,
  lastSeq: max(chat.lastSeq, lastSeq ?? 0),
  read: max(chat.read, read ?? 0),
  received: max(chat.received, received ?? 0),
  lastDeleteId: max(chat.lastDeleteId, lastDeleteId ?? 0),
  public: chat.public,
  private: chat.private,
  seen: switch ((chat.seen, seen)) {
    (final stored, null) => stored,
    (final stored?, final time?)
        when stored.when != null && !time.isAfter(stored.when!) =>
      stored,
    (final stored, final time?) => LastSeen(
      when: time,
      userAgent: stored?.userAgent,
    ),
  },
);

/// [chat] with its presence set to [online].
Subscription withPresence(Subscription chat, {required bool online}) =>
    chat.online == online
    ? chat
    : Subscription(
        topic: chat.topic,
        userId: chat.userId,
        updated: chat.updated,
        deleted: chat.deleted,
        lastMessageAt: chat.lastMessageAt,
        access: chat.access,
        online: online,
        lastSeq: chat.lastSeq,
        read: chat.read,
        received: chat.received,
        lastDeleteId: chat.lastDeleteId,
        public: chat.public,
        private: chat.private,
        seen: chat.seen,
      );

/// [chat] without presence: offline, and no last seen.
Subscription withoutPresence(Subscription chat) =>
    !chat.online && chat.seen == null
    ? chat
    : Subscription(
        topic: chat.topic,
        userId: chat.userId,
        updated: chat.updated,
        deleted: chat.deleted,
        lastMessageAt: chat.lastMessageAt,
        access: chat.access,
        lastSeq: chat.lastSeq,
        read: chat.read,
        received: chat.received,
        lastDeleteId: chat.lastDeleteId,
        public: chat.public,
        private: chat.private,
      );

/// [description] without the peer's last seen.
TopicDescription descriptionWithoutPresence(TopicDescription description) =>
    description.seen == null
    ? description
    : TopicDescription(
        created: description.created,
        updated: description.updated,
        lastMessageAt: description.lastMessageAt,
        defaultAccess: description.defaultAccess,
        access: description.access,
        lastSeq: description.lastSeq,
        read: description.read,
        received: description.received,
        lastDeleteId: description.lastDeleteId,
        public: description.public,
        private: description.private,
      );

/// The "if modified since" for the next chat list sync: the newest change
/// the stored list has seen, less a millisecond, since the server only
/// returns what changed strictly after it.
DateTime? chatListWatermark(Iterable<Subscription> chats) {
  DateTime? newest;
  for (final chat in chats) {
    for (final time in [chat.updated, chat.lastMessageAt, chat.deleted]) {
      newest = _later(newest, time);
    }
  }
  return newest?.subtract(const Duration(milliseconds: 1));
}

DateTime? _later(DateTime? a, DateTime? b) {
  if (a == null) {
    return b;
  }
  if (b == null) {
    return a;
  }
  return b.isAfter(a) ? b : a;
}
