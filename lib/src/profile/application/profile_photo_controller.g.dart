// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_photo_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// A new profile photo: picked from [AttachmentSource.gallery] or the
/// camera, shrunk as the chat's photos, uploaded, then set in the profile by
/// ref. Loading while it runs, an error when it failed. Only the photo button
/// watches it.

@ProviderFor(ProfilePhotoController)
final profilePhotoControllerProvider = ProfilePhotoControllerProvider._();

/// A new profile photo: picked from [AttachmentSource.gallery] or the
/// camera, shrunk as the chat's photos, uploaded, then set in the profile by
/// ref. Loading while it runs, an error when it failed. Only the photo button
/// watches it.
final class ProfilePhotoControllerProvider
    extends $NotifierProvider<ProfilePhotoController, AsyncValue<void>> {
  /// A new profile photo: picked from [AttachmentSource.gallery] or the
  /// camera, shrunk as the chat's photos, uploaded, then set in the profile by
  /// ref. Loading while it runs, an error when it failed. Only the photo button
  /// watches it.
  ProfilePhotoControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profilePhotoControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profilePhotoControllerHash();

  @$internal
  @override
  ProfilePhotoController create() => ProfilePhotoController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<void>>(value),
    );
  }
}

String _$profilePhotoControllerHash() =>
    r'8f5a2ed67b6fb26b82b3c4a0dcfd500c263afc63';

/// A new profile photo: picked from [AttachmentSource.gallery] or the
/// camera, shrunk as the chat's photos, uploaded, then set in the profile by
/// ref. Loading while it runs, an error when it failed. Only the photo button
/// watches it.

abstract class _$ProfilePhotoController extends $Notifier<AsyncValue<void>> {
  AsyncValue<void> build();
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
    element.handleCreate(ref, build);
  }
}

/// What the last photo change failed with, if it did.

@ProviderFor(profilePhotoError)
final profilePhotoErrorProvider = ProfilePhotoErrorProvider._();

/// What the last photo change failed with, if it did.

final class ProfilePhotoErrorProvider
    extends $FunctionalProvider<Object?, Object?, Object?>
    with $Provider<Object?> {
  /// What the last photo change failed with, if it did.
  ProfilePhotoErrorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profilePhotoErrorProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profilePhotoErrorHash();

  @$internal
  @override
  $ProviderElement<Object?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Object? create(Ref ref) {
    return profilePhotoError(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Object? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Object?>(value),
    );
  }
}

String _$profilePhotoErrorHash() => r'65cb0c977162b70711cb76032b17e4b38f71dfd4';
