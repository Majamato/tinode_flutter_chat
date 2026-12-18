// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'read_chats.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The chats that have nothing new any more, for the host to take back their
/// notifications (`TinodeChat.onChatRead`): opened here, read on another
/// device, or gone. A chat may come more than once.
///
/// It goes by the chat list, since in a 1:1 chat the server's "read" push
/// names the reader, not the chat.

@ProviderFor(ReadChats)
final readChatsProvider = ReadChatsProvider._();

/// The chats that have nothing new any more, for the host to take back their
/// notifications (`TinodeChat.onChatRead`): opened here, read on another
/// device, or gone. A chat may come more than once.
///
/// It goes by the chat list, since in a 1:1 chat the server's "read" push
/// names the reader, not the chat.
final class ReadChatsProvider
    extends $NotifierProvider<ReadChats, Raw<Stream<String>>> {
  /// The chats that have nothing new any more, for the host to take back their
  /// notifications (`TinodeChat.onChatRead`): opened here, read on another
  /// device, or gone. A chat may come more than once.
  ///
  /// It goes by the chat list, since in a 1:1 chat the server's "read" push
  /// names the reader, not the chat.
  ReadChatsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'readChatsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$readChatsHash();

  @$internal
  @override
  ReadChats create() => ReadChats();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Raw<Stream<String>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Raw<Stream<String>>>(value),
    );
  }
}

String _$readChatsHash() => r'bb18bcc85cbda76be17a5ba9e4b25e4826074f57';

/// The chats that have nothing new any more, for the host to take back their
/// notifications (`TinodeChat.onChatRead`): opened here, read on another
/// device, or gone. A chat may come more than once.
///
/// It goes by the chat list, since in a 1:1 chat the server's "read" push
/// names the reader, not the chat.

abstract class _$ReadChats extends $Notifier<Raw<Stream<String>>> {
  Raw<Stream<String>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<Raw<Stream<String>>, Raw<Stream<String>>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Raw<Stream<String>>, Raw<Stream<String>>>,
              Raw<Stream<String>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
