// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'call_inputs.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How a call gets its audio, video and WebRTC link; tests override it
/// with a fake.

@ProviderFor(callMediaFactory)
final callMediaFactoryProvider = CallMediaFactoryProvider._();

/// How a call gets its audio, video and WebRTC link; tests override it
/// with a fake.

final class CallMediaFactoryProvider
    extends
        $FunctionalProvider<
          CallMediaFactory,
          CallMediaFactory,
          CallMediaFactory
        >
    with $Provider<CallMediaFactory> {
  /// How a call gets its audio, video and WebRTC link; tests override it
  /// with a fake.
  CallMediaFactoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'callMediaFactoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$callMediaFactoryHash();

  @$internal
  @override
  $ProviderElement<CallMediaFactory> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CallMediaFactory create(Ref ref) {
    return callMediaFactory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CallMediaFactory value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CallMediaFactory>(value),
    );
  }
}

String _$callMediaFactoryHash() => r'9f3f6a1c2db8e474dad2d777011ef8648da0b8b7';

/// How the caller's sounds play; tests override it with a fake.

@ProviderFor(callTones)
final callTonesProvider = CallTonesProvider._();

/// How the caller's sounds play; tests override it with a fake.

final class CallTonesProvider
    extends $FunctionalProvider<CallTones, CallTones, CallTones>
    with $Provider<CallTones> {
  /// How the caller's sounds play; tests override it with a fake.
  CallTonesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'callTonesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$callTonesHash();

  @$internal
  @override
  $ProviderElement<CallTones> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CallTones create(Ref ref) {
    return callTones(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CallTones value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CallTones>(value),
    );
  }
}

String _$callTonesHash() => r'5bddf2abacd0466e0edecd7d5d048b61190712d3';

/// Gives the host's own ICE servers for each call; null when it has none.
/// `createTinodeContainer` overrides it with the host's.

@ProviderFor(hostIceServers)
final hostIceServersProvider = HostIceServersProvider._();

/// Gives the host's own ICE servers for each call; null when it has none.
/// `createTinodeContainer` overrides it with the host's.

final class HostIceServersProvider
    extends
        $FunctionalProvider<HostIceServers?, HostIceServers?, HostIceServers?>
    with $Provider<HostIceServers?> {
  /// Gives the host's own ICE servers for each call; null when it has none.
  /// `createTinodeContainer` overrides it with the host's.
  HostIceServersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hostIceServersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hostIceServersHash();

  @$internal
  @override
  $ProviderElement<HostIceServers?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HostIceServers? create(Ref ref) {
    return hostIceServers(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HostIceServers? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HostIceServers?>(value),
    );
  }
}

String _$hostIceServersHash() => r'38ba6f404b7580636430c69b0182344b9ef0ea84';

/// The texts of the system's call screens; `createTinodeContainer`
/// overrides it with the host's.

@ProviderFor(systemCallTexts)
final systemCallTextsProvider = SystemCallTextsProvider._();

/// The texts of the system's call screens; `createTinodeContainer`
/// overrides it with the host's.

final class SystemCallTextsProvider
    extends
        $FunctionalProvider<SystemCallTexts, SystemCallTexts, SystemCallTexts>
    with $Provider<SystemCallTexts> {
  /// The texts of the system's call screens; `createTinodeContainer`
  /// overrides it with the host's.
  SystemCallTextsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'systemCallTextsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$systemCallTextsHash();

  @$internal
  @override
  $ProviderElement<SystemCallTexts> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SystemCallTexts create(Ref ref) {
    return systemCallTexts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SystemCallTexts value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SystemCallTexts>(value),
    );
  }
}

String _$systemCallTextsHash() => r'363d27c337673655bcee81e3b79c2426dd1b93bb';

/// The phone's own call screens, unless the host turned them off; tests
/// override it with a fake.

@ProviderFor(systemCalls)
final systemCallsProvider = SystemCallsProvider._();

/// The phone's own call screens, unless the host turned them off; tests
/// override it with a fake.

final class SystemCallsProvider
    extends $FunctionalProvider<SystemCalls, SystemCalls, SystemCalls>
    with $Provider<SystemCalls> {
  /// The phone's own call screens, unless the host turned them off; tests
  /// override it with a fake.
  SystemCallsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'systemCallsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$systemCallsHash();

  @$internal
  @override
  $ProviderElement<SystemCalls> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SystemCalls create(Ref ref) {
    return systemCalls(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SystemCalls value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SystemCalls>(value),
    );
  }
}

String _$systemCallsHash() => r'5c0b053c39618a22323f8f984e893c41967e2ad2';
