// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_relay.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Takes the pushes the host's push service receives, on screen or in its
/// background isolate, while the app lives in this process
/// (`TinodeMessages`), through the port it names after the server
/// ([pushPortNamesProvider]): the logged-in session handles them on its own
/// connection. A suspended one stays so, since attaching `me` again would
/// show the user online: it fetches over a connection apart
/// ([ChatSession.applyPushApart]).

@ProviderFor(PushRelay)
final pushRelayProvider = PushRelayProvider._();

/// Takes the pushes the host's push service receives, on screen or in its
/// background isolate, while the app lives in this process
/// (`TinodeMessages`), through the port it names after the server
/// ([pushPortNamesProvider]): the logged-in session handles them on its own
/// connection. A suspended one stays so, since attaching `me` again would
/// show the user online: it fetches over a connection apart
/// ([ChatSession.applyPushApart]).
final class PushRelayProvider extends $NotifierProvider<PushRelay, void> {
  /// Takes the pushes the host's push service receives, on screen or in its
  /// background isolate, while the app lives in this process
  /// (`TinodeMessages`), through the port it names after the server
  /// ([pushPortNamesProvider]): the logged-in session handles them on its own
  /// connection. A suspended one stays so, since attaching `me` again would
  /// show the user online: it fetches over a connection apart
  /// ([ChatSession.applyPushApart]).
  PushRelayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushRelayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushRelayHash();

  @$internal
  @override
  PushRelay create() => PushRelay();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$pushRelayHash() => r'10d717878570fd464b791dc93351917df0faa34e';

/// Takes the pushes the host's push service receives, on screen or in its
/// background isolate, while the app lives in this process
/// (`TinodeMessages`), through the port it names after the server
/// ([pushPortNamesProvider]): the logged-in session handles them on its own
/// connection. A suspended one stays so, since attaching `me` again would
/// show the user online: it fetches over a connection apart
/// ([ChatSession.applyPushApart]).

abstract class _$PushRelay extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
