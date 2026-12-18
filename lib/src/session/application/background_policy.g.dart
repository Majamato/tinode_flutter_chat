// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'background_policy.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the app is on screen. Suspends the session a while after it is
/// hidden and resumes it when it is shown again. During a call the session
/// stays open: a call that begins in the background, e.g. accepted on the
/// lock screen, resumes it, and the grace starts when the call ends.
///
/// An open session stays open while [holdOpen] works. A suspended one isn't
/// opened for a push (see `PushRelay`): that would show the user online.

@ProviderFor(BackgroundPolicy)
final backgroundPolicyProvider = BackgroundPolicyProvider._();

/// Whether the app is on screen. Suspends the session a while after it is
/// hidden and resumes it when it is shown again. During a call the session
/// stays open: a call that begins in the background, e.g. accepted on the
/// lock screen, resumes it, and the grace starts when the call ends.
///
/// An open session stays open while [holdOpen] works. A suspended one isn't
/// opened for a push (see `PushRelay`): that would show the user online.
final class BackgroundPolicyProvider
    extends $NotifierProvider<BackgroundPolicy, bool> {
  /// Whether the app is on screen. Suspends the session a while after it is
  /// hidden and resumes it when it is shown again. During a call the session
  /// stays open: a call that begins in the background, e.g. accepted on the
  /// lock screen, resumes it, and the grace starts when the call ends.
  ///
  /// An open session stays open while [holdOpen] works. A suspended one isn't
  /// opened for a push (see `PushRelay`): that would show the user online.
  BackgroundPolicyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundPolicyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundPolicyHash();

  @$internal
  @override
  BackgroundPolicy create() => BackgroundPolicy();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$backgroundPolicyHash() => r'6172e4577a290a676f39ec3e210b782bc4500c4a';

/// Whether the app is on screen. Suspends the session a while after it is
/// hidden and resumes it when it is shown again. During a call the session
/// stays open: a call that begins in the background, e.g. accepted on the
/// lock screen, resumes it, and the grace starts when the call ends.
///
/// An open session stays open while [holdOpen] works. A suspended one isn't
/// opened for a push (see `PushRelay`): that would show the user online.

abstract class _$BackgroundPolicy extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
