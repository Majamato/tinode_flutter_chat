import 'dart:async';
import 'dart:developer';

import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/attachments/application/attachment_file.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_session.dart';
import 'package:tinode_flutter_chat/src/profile/application/saved_profile_controller.dart';
import 'package:tinode_flutter_chat/src/profile/domain/my_profile.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/shared/application/build_lifetime.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

part 'profile_controller.g.dart';

/// The user's own profile, for the settings and the profile screen: this
/// device's copy at once, also offline, while it checks the server's.
///
/// It checks each time one of those screens shows, and on a connect while
/// one does; never while they are hidden. A change shows once its photo has
/// downloaded, the name and the photo together. Without a copy it waits for
/// the server; offline it then fails with a lost connection, until the next
/// check.
@riverpod
class ProfileController extends _$ProfileController {
  /// Goes up with every save, which is newer than a check under way.
  var _saves = 0;

  /// Holds a new photo's file until the avatars watch it.
  ProviderSubscription<Object?>? _photo;

  @override
  FutureOr<MyProfile> build() {
    final session = ref.watch(activeSessionProvider);
    if (session == null) {
      throw const ConnectionLostException();
    }
    final lifetime = BuildLifetime(ref);
    var shown = true;
    var checking = false;
    Future<void> check() async {
      if (checking || !shown || session.status is! Connected) {
        return;
      }
      checking = true;
      await _check(session, lifetime);
      checking = false;
    }

    final connects = session.statusChanges
        .where((status) => status is Connected)
        .listen((_) => unawaited(check()));
    ref
      ..onDispose(() {
        _photo = null;
        unawaited(connects.cancel());
      })
      ..onCancel(() => shown = false)
      ..onResume(() {
        shown = true;
        // A screen that hides rebuilds, which listens for an instant: ask
        // only if it still shows after that.
        scheduleMicrotask(() => unawaited(check()));
      });

    // Read ahead with the tab bar: there is no frame without it.
    if (ref.read(savedProfileControllerProvider) case AsyncData(
      value: final saved?,
    )) {
      // Once this build is done.
      scheduleMicrotask(() => unawaited(check()));
      return saved;
    }
    return _load(session, lifetime, check);
  }

  /// The profile as the server has it now, to edit it from: the one shown may
  /// be an old copy, and saving that would undo another device's change.
  static Future<Profile> latest(ChatSession session) async =>
      (await session.description('me'))?.public ?? const Profile();

  /// This device saved [profile]: show it without asking the server.
  void saved(Profile profile) {
    _saves++;
    _show(MyProfile(profile));
  }

  /// Reads the profile again, e.g. after a failure.
  void reload() => ref.invalidateSelf();

  Future<MyProfile> _load(
    ChatSession session,
    BuildLifetime lifetime,
    Future<void> Function() check,
  ) async {
    final stored = await session.storedProfile();
    if (stored != null) {
      if (lifetime.isActive) {
        unawaited(check());
      }
      return MyProfile(stored);
    }
    final profile = MyProfile(await latest(session));
    if (lifetime.isActive) {
      ref.read(savedProfileControllerProvider.notifier).replace(profile);
    }
    return profile;
  }

  /// Shows the server's profile if it changed; what shows stays if it can't
  /// be read.
  Future<void> _check(ChatSession session, BuildLifetime lifetime) async {
    try {
      // After the build, whose result would replace this one.
      await future;
    } on Object {
      // It had nothing to show: this may.
    }
    if (!lifetime.isActive) {
      return;
    }
    final saves = _saves;
    try {
      final profile = MyProfile(await latest(session));
      if (!lifetime.isActive || profile == state.value) {
        return;
      }
      await _download(profile.photo?.ref);
      if (lifetime.isActive && saves == _saves) {
        _show(profile);
      }
    } on Object catch (e, stackTrace) {
      log(
        'Could not check the profile',
        name: 'tinode_flutter_chat',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Without the photo the rest still shows; the avatar gets it later.
  Future<void> _download(String? photoRef) async {
    if (photoRef == null || photoRef == state.value?.photo?.ref) {
      return;
    }
    final file = attachmentFileProvider(photoRef);
    _photo?.close();
    _photo = ref.listen(file, (_, _) {});
    try {
      await ref.read(file.future);
    } on Object {
      // The file's provider tries again on the next connect.
    }
  }

  void _show(MyProfile profile) {
    state = AsyncData(profile);
    ref.read(savedProfileControllerProvider.notifier).replace(profile);
  }
}

/// The user's own profile without checking the server, which is asked only
/// when this device has no copy; null until there is one. For screens where
/// the user doesn't look at their profile, e.g. a call.
@riverpod
MyProfile? knownProfile(Ref ref) =>
    switch (ref.watch(savedProfileControllerProvider)) {
      AsyncData(value: null) => ref.watch(profileControllerProvider).value,
      final saved => saved.value,
    };
