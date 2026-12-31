// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'add_to_group_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Adding the picked people to the group [topic], which must be attached:
/// loading while the server adds them, an error when it did not add them
/// all. Needs the link.

@ProviderFor(AddToGroupController)
final addToGroupControllerProvider = AddToGroupControllerFamily._();

/// Adding the picked people to the group [topic], which must be attached:
/// loading while the server adds them, an error when it did not add them
/// all. Needs the link.
final class AddToGroupControllerProvider
    extends $NotifierProvider<AddToGroupController, AsyncValue<void>> {
  /// Adding the picked people to the group [topic], which must be attached:
  /// loading while the server adds them, an error when it did not add them
  /// all. Needs the link.
  AddToGroupControllerProvider._({
    required AddToGroupControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'addToGroupControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$addToGroupControllerHash();

  @override
  String toString() {
    return r'addToGroupControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  AddToGroupController create() => AddToGroupController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<void>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AddToGroupControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$addToGroupControllerHash() =>
    r'b464faccb19076c4eb890882e0cc1d5a25bb8d68';

/// Adding the picked people to the group [topic], which must be attached:
/// loading while the server adds them, an error when it did not add them
/// all. Needs the link.

final class AddToGroupControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          AddToGroupController,
          AsyncValue<void>,
          AsyncValue<void>,
          AsyncValue<void>,
          String
        > {
  AddToGroupControllerFamily._()
    : super(
        retry: null,
        name: r'addToGroupControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Adding the picked people to the group [topic], which must be attached:
  /// loading while the server adds them, an error when it did not add them
  /// all. Needs the link.

  AddToGroupControllerProvider call(String topic) =>
      AddToGroupControllerProvider._(argument: topic, from: this);

  @override
  String toString() => r'addToGroupControllerProvider';
}

/// Adding the picked people to the group [topic], which must be attached:
/// loading while the server adds them, an error when it did not add them
/// all. Needs the link.

abstract class _$AddToGroupController extends $Notifier<AsyncValue<void>> {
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

/// Whether the user may add members to the group.

@ProviderFor(canAddToGroup)
final canAddToGroupProvider = CanAddToGroupFamily._();

/// Whether the user may add members to the group.

final class CanAddToGroupProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the user may add members to the group.
  CanAddToGroupProvider._({
    required CanAddToGroupFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'canAddToGroupProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$canAddToGroupHash();

  @override
  String toString() {
    return r'canAddToGroupProvider'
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
    return canAddToGroup(ref, argument);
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
    return other is CanAddToGroupProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$canAddToGroupHash() => r'7261460947d95c2a5308508716003cd65b27c687';

/// Whether the user may add members to the group.

final class CanAddToGroupFamily extends $Family
    with $FunctionalFamilyOverride<bool, String> {
  CanAddToGroupFamily._()
    : super(
        retry: null,
        name: r'canAddToGroupProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether the user may add members to the group.

  CanAddToGroupProvider call(String topic) =>
      CanAddToGroupProvider._(argument: topic, from: this);

  @override
  String toString() => r'canAddToGroupProvider';
}

/// Whether [userId] is in the group already, so they can't be picked.

@ProviderFor(isInGroup)
final isInGroupProvider = IsInGroupFamily._();

/// Whether [userId] is in the group already, so they can't be picked.

final class IsInGroupProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether [userId] is in the group already, so they can't be picked.
  IsInGroupProvider._({
    required IsInGroupFamily super.from,
    required (String, String) super.argument,
  }) : super(
         retry: null,
         name: r'isInGroupProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$isInGroupHash();

  @override
  String toString() {
    return r'isInGroupProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as (String, String);
    return isInGroup(ref, argument.$1, argument.$2);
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
    return other is IsInGroupProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$isInGroupHash() => r'98c15bb7928f3f3e4b241969f51154e221acfae1';

/// Whether [userId] is in the group already, so they can't be picked.

final class IsInGroupFamily extends $Family
    with $FunctionalFamilyOverride<bool, (String, String)> {
  IsInGroupFamily._()
    : super(
        retry: null,
        name: r'isInGroupProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether [userId] is in the group already, so they can't be picked.

  IsInGroupProvider call(String topic, String userId) =>
      IsInGroupProvider._(argument: (topic, userId), from: this);

  @override
  String toString() => r'isInGroupProvider';
}
