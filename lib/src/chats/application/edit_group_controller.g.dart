// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'edit_group_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Changing a group's name and photo, which only its owner may: loading
/// while it saves, an error when that failed. Needs the link.

@ProviderFor(EditGroupController)
final editGroupControllerProvider = EditGroupControllerFamily._();

/// Changing a group's name and photo, which only its owner may: loading
/// while it saves, an error when that failed. Needs the link.
final class EditGroupControllerProvider
    extends $NotifierProvider<EditGroupController, AsyncValue<void>> {
  /// Changing a group's name and photo, which only its owner may: loading
  /// while it saves, an error when that failed. Needs the link.
  EditGroupControllerProvider._({
    required EditGroupControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'editGroupControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$editGroupControllerHash();

  @override
  String toString() {
    return r'editGroupControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  EditGroupController create() => EditGroupController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<void>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is EditGroupControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$editGroupControllerHash() =>
    r'd7177b0a24a75bf3e1962623c88dbfdda292f0d2';

/// Changing a group's name and photo, which only its owner may: loading
/// while it saves, an error when that failed. Needs the link.

final class EditGroupControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          EditGroupController,
          AsyncValue<void>,
          AsyncValue<void>,
          AsyncValue<void>,
          String
        > {
  EditGroupControllerFamily._()
    : super(
        retry: null,
        name: r'editGroupControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Changing a group's name and photo, which only its owner may: loading
  /// while it saves, an error when that failed. Needs the link.

  EditGroupControllerProvider call(String topic) =>
      EditGroupControllerProvider._(argument: topic, from: this);

  @override
  String toString() => r'editGroupControllerProvider';
}

/// Changing a group's name and photo, which only its owner may: loading
/// while it saves, an error when that failed. Needs the link.

abstract class _$EditGroupController extends $Notifier<AsyncValue<void>> {
  late final _$args = ref.$arg as String;
  String get topic => _$args;

  AsyncValue<void> build(String topic);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, AsyncValue<void>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, AsyncValue<void>>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

/// Whether the user may change the group's name and photo: they own it.

@ProviderFor(canEditGroup)
final canEditGroupProvider = CanEditGroupFamily._();

/// Whether the user may change the group's name and photo: they own it.

final class CanEditGroupProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the user may change the group's name and photo: they own it.
  CanEditGroupProvider._({
    required CanEditGroupFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'canEditGroupProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$canEditGroupHash();

  @override
  String toString() {
    return r'canEditGroupProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as String;
    return canEditGroup(ref, argument);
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
    return other is CanEditGroupProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$canEditGroupHash() => r'686ee4839d204c4bd153885e56522678dc320604';

/// Whether the user may change the group's name and photo: they own it.

final class CanEditGroupFamily extends $Family
    with $FunctionalFamilyOverride<bool, String> {
  CanEditGroupFamily._()
    : super(
        retry: null,
        name: r'canEditGroupProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether the user may change the group's name and photo: they own it.

  CanEditGroupProvider call(String topic) =>
      CanEditGroupProvider._(argument: topic, from: this);

  @override
  String toString() => r'canEditGroupProvider';
}
