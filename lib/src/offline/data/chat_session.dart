import 'dart:typed_data';

import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/local_file.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/outgoing_attachment.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/picked_file.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/video_trim.dart';
import 'package:tinode_flutter_chat/src/offline/domain/call_page.dart';
import 'package:tinode_flutter_chat/src/offline/domain/chat_end.dart';
import 'package:tinode_flutter_chat/src/offline/domain/history_page.dart';
import 'package:tinode_flutter_chat/src/offline/domain/latest_message.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outbox_event.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outgoing_message.dart';
import 'package:tinode_flutter_chat/src/push/domain/tinode_push_names.dart';
import 'package:tinode_flutter_chat/src/search/domain/found_message.dart';
import 'package:tinode_flutter_chat/src/session/data/tinode_session.dart';

/// A logged-in [TinodeSession] with a local cache: what the chats see.
///
/// It keeps what arrives in the cache, serves the chat list and history
/// from there first, and holds what the user does offline in an outbox
/// that is sent once the link is back.
abstract interface class ChatSession implements TinodeSession {
  /// The logged-in user, known even before the server answers.
  String get userId;

  /// The user's own profile as this device last had it, without asking the
  /// server; null when it never had it. `description('me')` fetches it and
  /// keeps it, and [updateProfile] keeps what it saved.
  Future<Profile?> storedProfile();

  /// The cached chat list, without asking the server. [chatList] syncs it
  /// with the server and returns the result.
  Future<List<Subscription>> storedChatList();

  /// The cached members of [topic], without asking the server. [members]
  /// fetches them and keeps them.
  Future<List<Subscription>> storedMembers(String topic);

  /// Drops what this device has of [topic], a group the user is no longer
  /// in (its `Subscription.deleted` is set). Until then it can be read, but
  /// [attach] refuses it with a `FormerChatException`, as it does a direct
  /// chat whose other user deleted their account. Needs no link.
  Future<void> forgetChat(String topic);

  /// The chats that came to their end on the server. For a direct chat `pres
  /// gone` doesn't say which end it was, so listen here instead.
  Stream<ChatEnd> get endedChats;

  /// The newest cached messages of [topic], without asking the server.
  Future<HistoryPage> storedPage(String topic, {required int limit});

  /// The newest message of each cached chat, or only of [topic], for the
  /// chat list's preview. Never asks the server: the session catches up in
  /// the background a chat that gets a `pres msg`, with the members a
  /// preview needs, and [storedChanges] then names it.
  Future<Map<String, LatestMessage>> storedLatestMessages({String? topic});

  /// Acts on [push], which the host's push service received while this
  /// session lives, e.g. with the app in the background: the chat it is
  /// about is brought up to it. Completes once done.
  Future<void> applyPush(TinodePush push);

  /// [applyPush] while this session's link is down on purpose ([suspend]):
  /// through a link of its own, opened with [connect] if the push needs one
  /// and closed after. It attaches only the chat, never `me`, so the user
  /// isn't shown online.
  Future<void> applyPushApart(
    TinodePush push,
    Future<TinodeSession> Function() connect,
  );

  /// What the cache names for a notification of [push], and whether to show
  /// one, whatever the server's `silent` says. Never asks the server.
  Future<TinodePushNames> storedPushNames(TinodePush push);

  /// The chat list shows [topic]'s newest message: while it does, the chat
  /// is caught up, now and after each sync of the list, so that
  /// [storedLatestMessages] has it. Each call watches once more, and
  /// [unwatchLatest] undoes one.
  void watchLatest(String topic);
  void unwatchLatest(String topic);

  /// The calls history shows: while it does, the direct chats the cache is
  /// behind on are caught up, so that their calls reach the call log. Each
  /// call watches once more, and [unwatchCalls] undoes one.
  void watchCalls();
  void unwatchCalls();

  /// The seqs past each chat's read marker that the cache shows aren't
  /// unread messages (see `uncountedBy`), or only [topic]'s. Never asks the
  /// server; [storedChanges] names the chats to read again.
  Future<Map<String, Set<int>>> storedUncountedSeqs({String? topic});

  /// The calls in the call log, newest first, each with its updates; see
  /// `CallLog.page`. Never asks the server.
  Future<CallPage> storedCallPage({
    Set<String>? topics,
    CallKey? before,
    CallKey? from,
    int? limit,
  });

  /// The chats the call log holds anything of; never asks the server.
  Future<Set<String>> storedCallTopics();

  /// Up to [limit] messages before [before]: from the cache where it has
  /// them, from the server for the gaps. Offline, only what is cached.
  Future<HistoryPage> olderPage(
    String topic, {
    required int before,
    required int limit,
  });

  /// Fetches what arrived after the newest cached message and the
  /// deletions missed meanwhile. The topic must be attached.
  Future<CatchUp> catchUp(String topic, {required int limit});

  /// The messages of [topic] still in the outbox, oldest first.
  Future<List<OutgoingMessage>> storedOutgoing(String topic);

  /// Queues [content] and sends it as soon as the link allows.
  Future<OutgoingMessage> send(String topic, MessageContent content);

  /// Queues [content] as the new content of message [seq], the user's own,
  /// and sends it as soon as the link allows. It takes the place of an
  /// earlier edit of that message still waiting. [seq] is the message's own,
  /// also when it was edited before.
  Future<OutgoingMessage> edit(String topic, int seq, MessageContent content);

  /// Queues an image, file or voice message (`PickedFile.voice`) with an
  /// optional [caption]. The file is
  /// copied in first, so it survives the picker's temporary copy; the
  /// outbox uploads it once the message is next in its chat, then sends
  /// the message. Throws `FileTooLargeException` for a file over the
  /// server's limit, when it is known.
  Future<OutgoingMessage> sendAttachment(
    String topic,
    PickedFile file, {
    String caption = '',
  });

  /// Copies [file] in and reads what its message will say about it, without
  /// queuing anything, so that [sendStaged] has nothing slow left to do.
  /// Throws `FileTooLargeException` for a file over the server's limit.
  Future<OutgoingAttachment> stageAttachment(PickedFile file);

  /// Whether a video can be trimmed here: it needs the compressor.
  bool get canTrimVideos;

  /// [count] small stills of the picked video [file], of [duration], to
  /// choose its part by; none where videos can't be trimmed.
  Stream<Uint8List?> videoFrames(
    PickedFile file, {
    required int count,
    required Duration duration,
  });

  /// What [stageAttachment] returned, to send only its [trim] part.
  Future<OutgoingAttachment> trimStaged(
    OutgoingAttachment attachment,
    VideoTrim trim,
  );

  /// Queues what [stageAttachment] returned, with an optional [caption].
  /// Throws `FileTooLargeException` for a whole video that can't fit the
  /// limit even compressed, and deletes its staged copy.
  Future<OutgoingMessage> sendStaged(
    String topic,
    OutgoingAttachment attachment, {
    String caption = '',
  });

  /// Deletes the staged copy of what [stageAttachment] returned, when it
  /// won't be sent.
  Future<void> discardStaged(OutgoingAttachment attachment);

  /// The staged copy of an outgoing attachment, while it is not sent.
  Future<LocalFile?> stagedFile(String stagedId);

  /// Queues a failed message again.
  Future<void> retry(String clientId);

  /// Drops a queued or failed message, cancelling the upload of its
  /// attachment. Throws [StateError] while the message itself is on its
  /// way to the server.
  Future<void> discard(String clientId);

  /// Deletes messages now in the cache, and on the server once the link
  /// allows: for this user, or with [forEveryone] for all. Their edits go
  /// with them: to the server those are messages of their own.
  Future<void> delete(
    String topic,
    List<SeqRange> ranges, {
    required bool forEveryone,
  });

  /// The file [ref] names, if this device has it: downloaded before, or
  /// sent from here. Never asks the server. With [keep], see [fetchFile].
  Future<LocalFile?> cachedFile(String ref, {bool keep = false});

  /// The file [ref] names: from the cache, or downloaded into it. Callers
  /// asking for the same file share one download; [onProgress] reports
  /// the bytes received and the total, when the server sends it.
  ///
  /// With [keep] (voice messages), the file is kept instead: the OS and
  /// the cache limit never clear it, and it goes when a message holding
  /// it is deleted, with its chat, or at logout.
  Future<LocalFile> fetchFile(
    String ref, {
    bool keep = false,
    void Function(int received, int? total)? onProgress,
  });

  /// The cached messages of [topic] matching [match] (see `messageMatch`),
  /// newest first, and before seq [before] when given. Never asks the
  /// server, which has no message search.
  Future<List<FoundMessage>> searchMessages(
    String topic,
    String match, {
    required int limit,
    int? before,
  });

  /// Changes of the outbox, for the chats that show it.
  Stream<OutboxEvent> get outbox;

  /// Messages deleted here, on another device or by others.
  Stream<TopicDeletion> get deletions;

  /// The topics whose cached messages or members just changed: a message
  /// arrived, a page or the members were fetched, a message was deleted or
  /// a member read further. What changed is in the cache once it fires.
  Stream<String> get storedChanges;
}
