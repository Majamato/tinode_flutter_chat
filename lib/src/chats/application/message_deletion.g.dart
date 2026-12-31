// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message_deletion.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the user can delete message [seq] for everyone: they may in this
/// chat, and the message isn't too old for the server. False until the
/// server has said its limit. Turns false by itself when the time is up.

@ProviderFor(canDeleteForEveryone)
final canDeleteForEveryoneProvider = CanDeleteForEveryoneFamily._();

/// Whether the user can delete message [seq] for everyone: they may in this
/// chat, and the message isn't too old for the server. False until the
/// server has said its limit. Turns false by itself when the time is up.

final class CanDeleteForEveryoneProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the user can delete message [seq] for everyone: they may in this
  /// chat, and the message isn't too old for the server. False until the
  /// server has said its limit. Turns false by itself when the time is up.
  CanDeleteForEveryoneProvider._({
    required CanDeleteForEveryoneFamily super.from,
    required (String, int) super.argument,
  }) : super(
         retry: null,
         name: r'canDeleteForEveryoneProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$canDeleteForEveryoneHash();

  @override
  String toString() {
    return r'canDeleteForEveryoneProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as (String, int);
    return canDeleteForEveryone(ref, argument.$1, argument.$2);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CanDeleteForEveryoneProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$canDeleteForEveryoneHash() =>
    r'ef7593b07481a33dfbed5bb47889b881e34d8451';

/// Whether the user can delete message [seq] for everyone: they may in this
/// chat, and the message isn't too old for the server. False until the
/// server has said its limit. Turns false by itself when the time is up.

final class CanDeleteForEveryoneFamily extends $Family
    with $FunctionalFamilyOverride<bool, (String, int)> {
  CanDeleteForEveryoneFamily._()
    : super(
        retry: null,
        name: r'canDeleteForEveryoneProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether the user can delete message [seq] for everyone: they may in this
  /// chat, and the message isn't too old for the server. False until the
  /// server has said its limit. Turns false by itself when the time is up.

  CanDeleteForEveryoneProvider call(String topic, int seq) =>
      CanDeleteForEveryoneProvider._(argument: (topic, seq), from: this);

  @override
  String toString() => r'canDeleteForEveryoneProvider';
}
