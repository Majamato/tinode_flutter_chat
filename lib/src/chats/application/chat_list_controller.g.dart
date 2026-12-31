// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_list_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(ChatListController)
final chatListControllerProvider = ChatListControllerProvider._();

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
final class ChatListControllerProvider
    extends $NotifierProvider<ChatListController, ChatListState> {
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
  ChatListControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatListControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatListControllerHash();

  @$internal
  @override
  ChatListController create() => ChatListController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChatListState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChatListState>(value),
    );
  }
}

String _$chatListControllerHash() =>
    r'9cde71d1b15c91f539c928399bc23440792f2695';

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

abstract class _$ChatListController extends $Notifier<ChatListState> {
  ChatListState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ChatListState, ChatListState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ChatListState, ChatListState>,
              ChatListState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// One chat of the list. List tiles watch single fields of it.

@ProviderFor(chatSummary)
final chatSummaryProvider = ChatSummaryFamily._();

/// One chat of the list. List tiles watch single fields of it.

final class ChatSummaryProvider
    extends $FunctionalProvider<ChatSummary?, ChatSummary?, ChatSummary?>
    with $Provider<ChatSummary?> {
  /// One chat of the list. List tiles watch single fields of it.
  ChatSummaryProvider._({
    required ChatSummaryFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'chatSummaryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$chatSummaryHash();

  @override
  String toString() {
    return r'chatSummaryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<ChatSummary?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ChatSummary? create(Ref ref) {
    final argument = this.argument as String;
    return chatSummary(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChatSummary? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChatSummary?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ChatSummaryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$chatSummaryHash() => r'bac3ada726a18146cdd4f1af113da1652ebf403c';

/// One chat of the list. List tiles watch single fields of it.

final class ChatSummaryFamily extends $Family
    with $FunctionalFamilyOverride<ChatSummary?, String> {
  ChatSummaryFamily._()
    : super(
        retry: null,
        name: r'chatSummaryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One chat of the list. List tiles watch single fields of it.

  ChatSummaryProvider call(String topic) =>
      ChatSummaryProvider._(argument: topic, from: this);

  @override
  String toString() => r'chatSummaryProvider';
}
