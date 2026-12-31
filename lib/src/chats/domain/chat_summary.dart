import 'dart:math';

import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/shared/domain/avatar_image.dart';
import 'package:tinode_flutter_chat/src/shared/domain/initials.dart';
import 'package:tinode_flutter_chat/src/shared/domain/presence_visibility.dart';
import 'package:tinode_flutter_chat/src/shared/domain/value_object.dart';

/// One entry of the chat list, as the list tile shows it.
final class ChatSummary with ValueObject {
  const ChatSummary({
    required this.topic,
    required this.kind,
    required this.title,
    this.photo,
    this.lastMessageAt,
    this.lastSeq = 0,
    this.read = 0,
    this.uncountedSeqs = const {},
    this.uncheckedFrom,
    this.canWrite = true,
    this.canDeleteForEveryone = false,
    this.isOwner = false,
    this.canManageMembers = false,
    this.canAddMembers = false,
    this.online = false,
    this.lastSeen,
    this.presenceHidden = false,
    this.muted = false,
    this.isFormer = false,
    this.hasUnsent = false,
  });

  factory ChatSummary.fromSubscription(Subscription subscription) {
    final topic = subscription.topic!;
    final name = subscription.public?.name?.trim();
    final hidden = subscription.public?.hidesPresence ?? false;
    final former = subscription.deleted != null;
    final mode = former ? AccessMode.none : subscription.access?.mode;
    return ChatSummary(
      topic: topic,
      kind: TopicKind.of(topic),
      title: switch (name) {
        final name? when name.isNotEmpty => name,
        _ when former && TopicKind.of(topic) == TopicKind.direct => '',
        _ => topic,
      },
      photo: AvatarImage.tryParse(subscription.public?.photo),
      lastMessageAt: subscription.lastMessageAt,
      lastSeq: subscription.lastSeq,
      read: subscription.read,
      canWrite: mode?.has(Permission.write) ?? true,
      canDeleteForEveryone: mode?.has(Permission.delete) ?? false,
      isOwner: mode?.has(Permission.owner) ?? false,
      canManageMembers: mode?.has(Permission.approve) ?? false,
      canAddMembers: mode?.has(Permission.share) ?? false,
      isFormer: former,
      online: !hidden && subscription.online,
      lastSeen: hidden ? null : subscription.seen?.when,
      presenceHidden: hidden,
      muted: !(subscription.access?.want.has(Permission.presence) ?? true),
    );
  }

  final String topic;
  final TopicKind kind;

  /// The profile name, or the topic name when there is none. Empty once the
  /// peer deleted their account, if this device never had their name.
  final String title;

  /// The profile photo, when it is sent inline.
  final AvatarImage? photo;
  final DateTime? lastMessageAt;
  final int lastSeq;

  /// Highest seq this user has read.
  final int read;

  /// The seqs known to be no unread message (see `uncountedBy`): they use
  /// up a seq, so [unread] leaves them out.
  final Set<int> uncountedSeqs;

  /// From this seq on, the server announced messages without saying whether
  /// they count, and the cache doesn't have them yet: [unread] waits for
  /// them. Null when there is nothing to wait for.
  final int? uncheckedFrom;

  /// False for channel followers, who can only read.
  final bool canWrite;

  /// The user may delete messages for everyone (`D`), e.g. a group's
  /// owner, while the server lets them: see `canDeleteForEveryoneProvider`.
  /// Others can delete only for themselves.
  final bool canDeleteForEveryone;

  /// The user owns the group (`O`): deleting it deletes it for everyone.
  final bool isOwner;

  /// The user may remove members (`A`), e.g. a group's owner.
  final bool canManageMembers;

  /// The user may add members (`S`): a group's owner, and by Tinode's
  /// default every member.
  final bool canAddMembers;

  /// The other user of a direct chat is online. Live only: the cache keeps
  /// no presence. For a group it means someone is attached, which the chat
  /// doesn't show.
  final bool online;

  /// When the other user of a direct chat was last online, if the server
  /// said or this device saw them go.
  final DateTime? lastSeen;

  /// The other user asked not to be shown online or with a last seen (see
  /// `PresenceVisibility`): [online] stays false and [lastSeen] null.
  final bool presenceHidden;

  /// The user turned off notifications for the chat: its `want` lacks
  /// presence (`P`), so the server sends no push for it.
  final bool muted;

  /// A group the user is no longer in: they were removed, left on another
  /// device, or it was deleted. The chat can be read as far as this device
  /// has it, and nothing else. Or a direct chat; see [accountDeleted].
  final bool isFormer;

  /// The other user of this direct chat deleted their account. What this
  /// device has of it can be read, and nothing else: the server gives its
  /// messages to nobody any more.
  bool get accountDeleted => isFormer && kind == TopicKind.direct;

  /// A message of the user's waits in the outbox, or failed. Kept only
  /// while nothing was sent yet in a direct chat, for [isListed].
  final bool hasUnsent;

  /// Whether the chat list shows the chat. A direct chat nobody wrote in
  /// doesn't show: the server makes one for both users as soon as one of
  /// them opens it.
  bool get isListed => kind != TopicKind.direct || lastSeq > 0 || hasUnsent;

  /// How many unread messages to show, without those from [uncheckedFrom] on.
  int get unread => _unreadUpTo(switch (uncheckedFrom) {
    final from? => min(from - 1, lastSeq),
    null => lastSeq,
  });

  /// Something may be unread, also from [uncheckedFrom] on.
  bool get hasNews => _unreadUpTo(lastSeq) > 0;

  int _unreadUpTo(int last) => last > read
      ? last -
            read -
            uncountedSeqs.where((seq) => seq > read && seq <= last).length
      : 0;

  /// Up to two letters for the avatar; see [initialsOf].
  String get initials => initialsOf(title);

  /// A new message [seq] arrived at [time]. Older news changes nothing.
  ChatSummary withMessage(int seq, DateTime time) => seq <= lastSeq
      ? this
      : _copy(
          lastSeq: seq,
          lastMessageAt: lastMessageAt == null || time.isAfter(lastMessageAt!)
              ? time
              : lastMessageAt,
        );

  /// [seqs] are no unread messages; see [uncountedSeqs].
  ChatSummary withUncounted(Set<int> seqs) => _copy(uncountedSeqs: seqs);

  /// See [uncheckedFrom].
  ChatSummary withUncheckedFrom(int? seq) => _copy(uncheckedFrom: () => seq);

  /// The user is no longer in the group; see [isFormer].
  ChatSummary asFormer() => ChatSummary(
    topic: topic,
    kind: kind,
    title: title,
    photo: photo,
    lastMessageAt: lastMessageAt,
    lastSeq: lastSeq,
    read: read,
    uncountedSeqs: uncountedSeqs,
    canWrite: false,
    muted: muted,
    isFormer: true,
  );

  /// See [hasUnsent].
  ChatSummary withUnsent({required bool unsent}) =>
      unsent == hasUnsent ? this : _copy(hasUnsent: unsent);

  /// The user read up to [seq]. A read marker never moves back.
  ChatSummary withRead(int seq) => seq <= read ? this : _copy(read: seq);

  /// The chat came online or went offline (`pres on` / `off`), the peer
  /// last seen at [lastSeen] when given.
  ChatSummary withOnline({required bool online, DateTime? lastSeen}) {
    if (presenceHidden) {
      return this;
    }
    final updated = online == this.online ? this : _copy(online: online);
    return lastSeen == null ? updated : updated.withLastSeen(lastSeen);
  }

  /// The peer was last seen at [time]. Last seen never moves back.
  ChatSummary withLastSeen(DateTime time) =>
      presenceHidden || (lastSeen != null && !time.isAfter(lastSeen!))
      ? this
      : _copy(lastSeen: time);

  ChatSummary _copy({
    int? lastSeq,
    DateTime? lastMessageAt,
    int? read,
    Set<int>? uncountedSeqs,
    int? Function()? uncheckedFrom,
    bool? online,
    DateTime? lastSeen,
    bool? hasUnsent,
  }) => ChatSummary(
    topic: topic,
    kind: kind,
    title: title,
    photo: photo,
    lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    lastSeq: lastSeq ?? this.lastSeq,
    read: read ?? this.read,
    uncountedSeqs: uncountedSeqs ?? this.uncountedSeqs,
    uncheckedFrom: uncheckedFrom == null ? this.uncheckedFrom : uncheckedFrom(),
    canWrite: canWrite,
    canDeleteForEveryone: canDeleteForEveryone,
    isOwner: isOwner,
    canManageMembers: canManageMembers,
    canAddMembers: canAddMembers,
    online: online ?? this.online,
    lastSeen: lastSeen ?? this.lastSeen,
    presenceHidden: presenceHidden,
    muted: muted,
    isFormer: isFormer,
    hasUnsent: hasUnsent ?? this.hasUnsent,
  );

  @override
  List<Object?> get props => [
    topic,
    kind,
    title,
    photo,
    lastMessageAt,
    lastSeq,
    read,
    uncountedSeqs,
    uncheckedFrom,
    canWrite,
    canDeleteForEveryone,
    isOwner,
    canManageMembers,
    canAddMembers,
    online,
    lastSeen,
    presenceHidden,
    muted,
    isFormer,
    hasUnsent,
  ];
}
