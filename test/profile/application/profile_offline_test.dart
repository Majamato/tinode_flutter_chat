import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/src/profile/application/profile_controller.dart';
import 'package:tinode_flutter_chat/src/profile/application/saved_profile_controller.dart';
import 'package:tinode_flutter_chat/src/session/application/session_controller.dart';
import 'package:tinode_flutter_chat/src/session/domain/tinode_credentials.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

import '../../support/fake_attachment_picker.dart';
import '../../support/fake_tinode_session.dart';
import '../../support/test_container.dart';

/// The user's profile when the app is opened again.
void main() {
  late MemoryChatStoreOpener stores;

  setUp(() => stores = MemoryChatStoreOpener());

  FakeTinodeSession server(String name) =>
      FakeTinodeSession()..profile = Profile(name: name);

  /// Opens the app, which remembers its user, with the settings on screen.
  Future<(ProviderContainer, List<String?>)> open(
    FakeTinodeSession session,
  ) async {
    final container = createTestContainer(
      connector: connectTo(session),
      restorer: restoreTo(session),
      storeOpener: stores,
      credentials: TinodeCredentials.token(session.token),
    )..listen(sessionControllerProvider, (_, _) {});
    await container.read(sessionControllerProvider.future);
    final names = <String?>[];
    container.listen(profileControllerProvider.select((p) => p.value?.name), (
      _,
      name,
    ) {
      names.add(name);
    }, fireImmediately: true);
    await settle();
    await settle();
    return (container, names);
  }

  Future<void> openedBefore() async {
    final (container, names) = await open(server('Alice'));
    expect(names.last, 'Alice');
    container.dispose();
    await settle();
  }

  test('it shows without a server', () async {
    await openedBefore();
    final offline = server('Alicia')..reachable = false;
    final (_, names) = await open(offline);

    expect(names, [null, 'Alice']);
    expect(offline.calls, isNot(contains('description me')));
  });

  test("this device's copy shows first, then the server's", () async {
    await openedBefore();
    final (_, names) = await open(server('Alicia'));

    expect(names, [null, 'Alice', 'Alicia']);
  });

  test('a connect while it shows reads it again', () async {
    await openedBefore();
    final session = server('Alicia')..reachable = false;
    final (_, names) = await open(session);

    session.comeOnline();
    await settle();
    expect(names.last, 'Alicia');

    session
      ..emitStatus(const Reconnecting(attempt: 1, retryIn: Duration.zero))
      ..profile = const Profile(name: 'Alix')
      ..emitStatus(const Connected());
    await settle();
    expect(names.last, 'Alix');
  });

  test('with no copy yet, as after updating the app, an offline start loads '
      'it on connect', () async {
    final session = server('Alice')..reachable = false;
    await stores.rememberUser(testConfig.server, session.userId);
    final (container, names) = await open(session);
    await expectLater(
      container.read(profileControllerProvider.future),
      throwsA(
        isA<Exception>().having(
          ChatFailure.of,
          'failure',
          ChatFailure.connectionLost,
        ),
      ),
    );

    session.comeOnline();
    await settle();

    expect(names.last, 'Alice');
    expect(container.read(profileControllerProvider).hasError, isFalse);
  });

  test('hidden, it asks the server nothing until it shows again', () async {
    await openedBefore();
    final session = server('Alicia');
    final container = createTestContainer(
      connector: connectTo(session),
      restorer: restoreTo(session),
      storeOpener: stores,
      credentials: TinodeCredentials.token(session.token),
    )..listen(sessionControllerProvider, (_, _) {});
    await container.read(sessionControllerProvider.future);
    // The saved profile, as the tab bar reads it ahead.
    container.listen(savedProfileControllerProvider, (_, _) {});
    await settle();
    await settle();
    int checks() => session.calls.where((c) => c == 'description me').length;
    expect(container.read(savedProfileControllerProvider).value?.name, 'Alice');
    expect(checks(), 0);

    final shown = container.listen(profileControllerProvider, (_, _) {});
    expect(shown.read().value?.name, 'Alice', reason: 'at once');
    await settle();
    expect(shown.read().value?.name, 'Alicia');
    expect(checks(), 1);

    shown.pause();
    session
      ..profile = const Profile(name: 'Alix')
      ..emitStatus(const Connected());
    await settle();
    expect(checks(), 1);

    shown.resume();
    await settle();
    expect(checks(), 2);
    expect(shown.read().value?.name, 'Alix');
    expect(container.read(savedProfileControllerProvider).value?.name, 'Alix');
  });

  test('a new photo shows, with the new name, once it has downloaded, unless '
      'the user saved something meanwhile', () async {
    await openedBefore();
    const photo = ProfilePhoto(type: 'jpeg', ref: '/v0/file/s/new.jpg');
    final hold = Completer<void>();
    final session = server('Alicia')
      ..profile = const Profile(name: 'Alicia', photo: photo)
      ..files[photo.ref!] = pngBytes
      ..holdDownload = hold;
    final (container, names) = await open(session);
    expect(session.calls, contains('download ${photo.ref}'));
    expect(names, [null, 'Alice']);

    hold.complete();
    await settle();
    await settle();
    expect(names.last, 'Alicia');
    expect(
      container.read(profileControllerProvider).value?.photo?.ref,
      photo.ref,
    );

    const next = ProfilePhoto(type: 'jpeg', ref: '/v0/file/s/next.jpg');
    final again = session.holdDownload = Completer<void>();
    session
      ..files[next.ref!] = pngBytes
      ..profile = const Profile(name: 'Other', photo: next)
      ..emitStatus(const Connected());
    await settle();
    container
        .read(profileControllerProvider.notifier)
        .saved(const Profile(name: 'Mine'));
    again.complete();
    await settle();
    await settle();
    expect(names.last, 'Mine');
  });

  test('a photo that fails to download leaves the new name', () async {
    await openedBefore();
    final session = server('Alicia')
      ..profile = const Profile(
        name: 'Alicia',
        photo: ProfilePhoto(type: 'jpeg', ref: '/v0/file/s/gone.jpg'),
      );
    final (_, names) = await open(session);
    expect(names.last, 'Alicia');
  });

  test('a failed refresh leaves what shows', () async {
    await openedBefore();
    final session = server('Alicia')
      ..reachable = false
      ..failProfile = const ServerException(500, 'internal');
    final (container, names) = await open(session);

    session.comeOnline();
    await settle();

    expect(names.last, 'Alice');
    expect(container.read(profileControllerProvider).hasError, isFalse);
  });
}
