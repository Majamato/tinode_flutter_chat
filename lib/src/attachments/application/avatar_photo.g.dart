// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'avatar_photo.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Makes a photo picked for a profile or a group ready to upload.

@ProviderFor(avatarPhotoPreparer)
final avatarPhotoPreparerProvider = AvatarPhotoPreparerProvider._();

/// Makes a photo picked for a profile or a group ready to upload.

final class AvatarPhotoPreparerProvider
    extends
        $FunctionalProvider<
          AvatarPhotoPreparer,
          AvatarPhotoPreparer,
          AvatarPhotoPreparer
        >
    with $Provider<AvatarPhotoPreparer> {
  /// Makes a photo picked for a profile or a group ready to upload.
  AvatarPhotoPreparerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'avatarPhotoPreparerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$avatarPhotoPreparerHash();

  @$internal
  @override
  $ProviderElement<AvatarPhotoPreparer> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AvatarPhotoPreparer create(Ref ref) {
    return avatarPhotoPreparer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AvatarPhotoPreparer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AvatarPhotoPreparer>(value),
    );
  }
}

String _$avatarPhotoPreparerHash() =>
    r'7356252237210e11e6b1b666a69783e767de2cea';
