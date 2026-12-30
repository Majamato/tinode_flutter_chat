// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_policy.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Turns the OS's network changes into checks of the link. Only a hint:
/// the socket's own status decides what the user sees. While nobody is
/// logged in, a network that comes back also retries a connection that
/// failed: the login screen has no button for it, and learns from the server
/// what to offer.

@ProviderFor(NetworkPolicy)
final networkPolicyProvider = NetworkPolicyProvider._();

/// Turns the OS's network changes into checks of the link. Only a hint:
/// the socket's own status decides what the user sees. While nobody is
/// logged in, a network that comes back also retries a connection that
/// failed: the login screen has no button for it, and learns from the server
/// what to offer.
final class NetworkPolicyProvider
    extends $NotifierProvider<NetworkPolicy, void> {
  /// Turns the OS's network changes into checks of the link. Only a hint:
  /// the socket's own status decides what the user sees. While nobody is
  /// logged in, a network that comes back also retries a connection that
  /// failed: the login screen has no button for it, and learns from the server
  /// what to offer.
  NetworkPolicyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'networkPolicyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$networkPolicyHash();

  @$internal
  @override
  NetworkPolicy create() => NetworkPolicy();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$networkPolicyHash() => r'257b136d85049687a4601f065e1cdf1f31eaee24';

/// Turns the OS's network changes into checks of the link. Only a hint:
/// the socket's own status decides what the user sees. While nobody is
/// logged in, a network that comes back also retries a connection that
/// failed: the login screen has no button for it, and learns from the server
/// what to offer.

abstract class _$NetworkPolicy extends $Notifier<void> {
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
