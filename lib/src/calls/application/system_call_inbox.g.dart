// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'system_call_inbox.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What happens on the phone's own call screens, for the session that can act
/// on it. While there is none, e.g. as a call push just started the app, it
/// keeps the actions and wakes the connection.

@ProviderFor(systemCallInbox)
final systemCallInboxProvider = SystemCallInboxProvider._();

/// What happens on the phone's own call screens, for the session that can act
/// on it. While there is none, e.g. as a call push just started the app, it
/// keeps the actions and wakes the connection.

final class SystemCallInboxProvider
    extends
        $FunctionalProvider<SystemCallInbox, SystemCallInbox, SystemCallInbox>
    with $Provider<SystemCallInbox> {
  /// What happens on the phone's own call screens, for the session that can act
  /// on it. While there is none, e.g. as a call push just started the app, it
  /// keeps the actions and wakes the connection.
  SystemCallInboxProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'systemCallInboxProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$systemCallInboxHash();

  @$internal
  @override
  $ProviderElement<SystemCallInbox> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SystemCallInbox create(Ref ref) {
    return systemCallInbox(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SystemCallInbox value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SystemCallInbox>(value),
    );
  }
}

String _$systemCallInboxHash() => r'ef44c074310f9b585dba0d4711e299b33fac2457';
