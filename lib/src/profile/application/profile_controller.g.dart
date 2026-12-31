// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The user's own profile, for the settings and the profile screen: this
/// device's copy at once, also offline, while it checks the server's.
///
/// It checks each time one of those screens shows, and on a connect while
/// one does; never while they are hidden. A change shows once its photo has
/// downloaded, the name and the photo together. Without a copy it waits for
/// the server; offline it then fails with a lost connection, until the next
/// check.

@ProviderFor(ProfileController)
final profileControllerProvider = ProfileControllerProvider._();

/// The user's own profile, for the settings and the profile screen: this
/// device's copy at once, also offline, while it checks the server's.
///
/// It checks each time one of those screens shows, and on a connect while
/// one does; never while they are hidden. A change shows once its photo has
/// downloaded, the name and the photo together. Without a copy it waits for
/// the server; offline it then fails with a lost connection, until the next
/// check.
final class ProfileControllerProvider
    extends $AsyncNotifierProvider<ProfileController, MyProfile> {
  /// The user's own profile, for the settings and the profile screen: this
  /// device's copy at once, also offline, while it checks the server's.
  ///
  /// It checks each time one of those screens shows, and on a connect while
  /// one does; never while they are hidden. A change shows once its photo has
  /// downloaded, the name and the photo together. Without a copy it waits for
  /// the server; offline it then fails with a lost connection, until the next
  /// check.
  ProfileControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileControllerHash();

  @$internal
  @override
  ProfileController create() => ProfileController();
}

String _$profileControllerHash() => r'e8f9d6e1e69bf3eaf5e31a06529914387ed970ad';

/// The user's own profile, for the settings and the profile screen: this
/// device's copy at once, also offline, while it checks the server's.
///
/// It checks each time one of those screens shows, and on a connect while
/// one does; never while they are hidden. A change shows once its photo has
/// downloaded, the name and the photo together. Without a copy it waits for
/// the server; offline it then fails with a lost connection, until the next
/// check.

abstract class _$ProfileController extends $AsyncNotifier<MyProfile> {
  FutureOr<MyProfile> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<MyProfile>, MyProfile>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<MyProfile>, MyProfile>,
              AsyncValue<MyProfile>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The user's own profile without checking the server, which is asked only
/// when this device has no copy; null until there is one. For screens where
/// the user doesn't look at their profile, e.g. a call.

@ProviderFor(knownProfile)
final knownProfileProvider = KnownProfileProvider._();

/// The user's own profile without checking the server, which is asked only
/// when this device has no copy; null until there is one. For screens where
/// the user doesn't look at their profile, e.g. a call.

final class KnownProfileProvider
    extends $FunctionalProvider<MyProfile?, MyProfile?, MyProfile?>
    with $Provider<MyProfile?> {
  /// The user's own profile without checking the server, which is asked only
  /// when this device has no copy; null until there is one. For screens where
  /// the user doesn't look at their profile, e.g. a call.
  KnownProfileProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'knownProfileProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$knownProfileHash();

  @$internal
  @override
  $ProviderElement<MyProfile?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MyProfile? create(Ref ref) {
    return knownProfile(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MyProfile? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MyProfile?>(value),
    );
  }
}

String _$knownProfileHash() => r'1ac90ea7d16a09832ce09059d74712eb7657f4c5';
