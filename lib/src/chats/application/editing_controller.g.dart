// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'editing_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The message of one open chat that the user is editing, or null. It ends
/// with [finish], when the message is deleted, or with the chat.

@ProviderFor(EditingController)
final editingControllerProvider = EditingControllerFamily._();

/// The message of one open chat that the user is editing, or null. It ends
/// with [finish], when the message is deleted, or with the chat.
final class EditingControllerProvider
    extends $NotifierProvider<EditingController, EditedMessage?> {
  /// The message of one open chat that the user is editing, or null. It ends
  /// with [finish], when the message is deleted, or with the chat.
  EditingControllerProvider._({
    required EditingControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'editingControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$editingControllerHash();

  @override
  String toString() {
    return r'editingControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  EditingController create() => EditingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EditedMessage? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EditedMessage?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is EditingControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$editingControllerHash() => r'a3dc5ef2b5a839a143a7aa227994eb581a2070dd';

/// The message of one open chat that the user is editing, or null. It ends
/// with [finish], when the message is deleted, or with the chat.

final class EditingControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          EditingController,
          EditedMessage?,
          EditedMessage?,
          EditedMessage?,
          String
        > {
  EditingControllerFamily._()
    : super(
        retry: null,
        name: r'editingControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The message of one open chat that the user is editing, or null. It ends
  /// with [finish], when the message is deleted, or with the chat.

  EditingControllerProvider call(String topic) =>
      EditingControllerProvider._(argument: topic, from: this);

  @override
  String toString() => r'editingControllerProvider';
}

/// The message of one open chat that the user is editing, or null. It ends
/// with [finish], when the message is deleted, or with the chat.

abstract class _$EditingController extends $Notifier<EditedMessage?> {
  late final _$args = ref.$arg as String;
  String get topic => _$args;

  EditedMessage? build(String topic);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<EditedMessage?, EditedMessage?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<EditedMessage?, EditedMessage?>,
              EditedMessage?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

/// Whether the user can edit message [seq]: see `ChatMessage.isEditable`.

@ProviderFor(canEditMessage)
final canEditMessageProvider = CanEditMessageFamily._();

/// Whether the user can edit message [seq]: see `ChatMessage.isEditable`.

final class CanEditMessageProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the user can edit message [seq]: see `ChatMessage.isEditable`.
  CanEditMessageProvider._({
    required CanEditMessageFamily super.from,
    required (String, int) super.argument,
  }) : super(
         retry: null,
         name: r'canEditMessageProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$canEditMessageHash();

  @override
  String toString() {
    return r'canEditMessageProvider'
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
    return canEditMessage(ref, argument.$1, argument.$2);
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
    return other is CanEditMessageProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$canEditMessageHash() => r'b30c5a5f9e2f961603885df481ced969d6bee831';

/// Whether the user can edit message [seq]: see `ChatMessage.isEditable`.

final class CanEditMessageFamily extends $Family
    with $FunctionalFamilyOverride<bool, (String, int)> {
  CanEditMessageFamily._()
    : super(
        retry: null,
        name: r'canEditMessageProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether the user can edit message [seq]: see `ChatMessage.isEditable`.

  CanEditMessageProvider call(String topic, int seq) =>
      CanEditMessageProvider._(argument: (topic, seq), from: this);

  @override
  String toString() => r'canEditMessageProvider';
}
