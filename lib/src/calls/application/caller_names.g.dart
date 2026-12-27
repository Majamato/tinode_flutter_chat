// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'caller_names.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Who may call the user, as the chat list names them; null until it is
/// loaded, and once logged out. It loads the list, which shows the user
/// online: only for an app on screen.

@ProviderFor(callerNames)
final callerNamesProvider = CallerNamesProvider._();

/// Who may call the user, as the chat list names them; null until it is
/// loaded, and once logged out. It loads the list, which shows the user
/// online: only for an app on screen.

final class CallerNamesProvider
    extends $FunctionalProvider<CallerNames?, CallerNames?, CallerNames?>
    with $Provider<CallerNames?> {
  /// Who may call the user, as the chat list names them; null until it is
  /// loaded, and once logged out. It loads the list, which shows the user
  /// online: only for an app on screen.
  CallerNamesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'callerNamesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$callerNamesHash();

  @$internal
  @override
  $ProviderElement<CallerNames?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CallerNames? create(Ref ref) {
    return callerNames(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CallerNames? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CallerNames?>(value),
    );
  }
}

String _$callerNamesHash() => r'93b36b3bf5addadd39218a4201df46cc3cc895e9';
