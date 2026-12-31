// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_profile_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The user's own profile as this device last had it; null when it never
/// did. Never asks the server: `ProfileController` does, and says here what
/// it found.

@ProviderFor(SavedProfileController)
final savedProfileControllerProvider = SavedProfileControllerProvider._();

/// The user's own profile as this device last had it; null when it never
/// did. Never asks the server: `ProfileController` does, and says here what
/// it found.
final class SavedProfileControllerProvider
    extends $AsyncNotifierProvider<SavedProfileController, MyProfile?> {
  /// The user's own profile as this device last had it; null when it never
  /// did. Never asks the server: `ProfileController` does, and says here what
  /// it found.
  SavedProfileControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedProfileControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedProfileControllerHash();

  @$internal
  @override
  SavedProfileController create() => SavedProfileController();
}

String _$savedProfileControllerHash() =>
    r'd8373c3063a7b1291fc01b686fccc7c748bed61c';

/// The user's own profile as this device last had it; null when it never
/// did. Never asks the server: `ProfileController` does, and says here what
/// it found.

abstract class _$SavedProfileController extends $AsyncNotifier<MyProfile?> {
  FutureOr<MyProfile?> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<MyProfile?>, MyProfile?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<MyProfile?>, MyProfile?>,
              AsyncValue<MyProfile?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The file of the saved profile's photo given by ref, if this device has
/// it. Never downloads it.

@ProviderFor(savedProfilePhoto)
final savedProfilePhotoProvider = SavedProfilePhotoProvider._();

/// The file of the saved profile's photo given by ref, if this device has
/// it. Never downloads it.

final class SavedProfilePhotoProvider
    extends
        $FunctionalProvider<
          AsyncValue<LocalFile?>,
          LocalFile?,
          FutureOr<LocalFile?>
        >
    with $FutureModifier<LocalFile?>, $FutureProvider<LocalFile?> {
  /// The file of the saved profile's photo given by ref, if this device has
  /// it. Never downloads it.
  SavedProfilePhotoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedProfilePhotoProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedProfilePhotoHash();

  @$internal
  @override
  $FutureProviderElement<LocalFile?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<LocalFile?> create(Ref ref) {
    return savedProfilePhoto(ref);
  }
}

String _$savedProfilePhotoHash() => r'ddb851f376c7bc32861a834fdcb49a6302d1f95d';
