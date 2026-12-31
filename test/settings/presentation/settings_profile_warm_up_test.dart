import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/app/presentation/home/home_tab_bar.dart';
import 'package:tinode_flutter_chat/src/attachments/data/memory_file_store.dart';
import 'package:tinode_flutter_chat/src/offline/data/chat_store_opener.dart';
import 'package:tinode_flutter_chat/src/settings/presentation/settings_profile_tile.dart';
import 'package:tinode_flutter_chat/src/settings/presentation/settings_profile_warm_up.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/fake_attachment_picker.dart';
import '../../support/fake_tinode_session.dart';
import '../../support/pump_tinode_chat.dart';

const strings = TinodeChatStrings();
const photoRef = '/v0/file/s/me.png';

void main() {
  late MemoryChatStoreOpener stores;
  late MemoryFileStoreOpener files;

  setUp(() {
    stores = MemoryChatStoreOpener();
    files = MemoryFileStoreOpener();
  });

  /// Starts the app with nothing in memory, as after closing it.
  Future<FakeTinodeSession> start(
    WidgetTester tester, {
    bool reachable = true,
    bool opensSettings = false,
  }) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    imageCache
      ..clear()
      ..clearLiveImages();
    final session = FakeTinodeSession()
      ..reachable = reachable
      ..files[photoRef] = pngBytes
      ..profile = const Profile(
        name: 'Alice',
        photo: ProfilePhoto(type: 'png', ref: photoRef),
      );
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      tabBar: true,
      storeOpener: stores,
      fileStoreOpener: files,
    );
    if (opensSettings) {
      await openTab(tester, strings.settingsTitle);
    }
    return session;
  }

  testWidgets('the settings open with the name and the photo in their first '
      'frame, also offline', (tester) async {
    await start(tester, opensSettings: true);
    final session = await start(tester, reachable: false);
    await waitForPhoto(tester);
    await tester.tap(tabNamed(strings.settingsTitle));
    await tester.pump();
    expectTile(tester, name: 'Alice');
    expect(session.calls, isNot(contains(startsWith('download'))));
  });

  testWidgets('a new photo takes the place of the old one with nothing in '
      'between', (tester) async {
    final session = await start(tester, opensSettings: true);
    await settlePhoto(tester);
    final old = expectTile(tester, name: 'Alice');

    const next = '/v0/file/s/next.png';
    final hold = session.holdDownload = Completer<void>();
    session
      ..files[next] = Uint8List.fromList(pngBytes)
      ..profile = const Profile(
        name: 'Alicia',
        photo: ProfilePhoto(type: 'png', ref: next),
      )
      ..emitStatus(const Connected());
    await tester.pumpAndSettle();
    expect(expectTile(tester, name: 'Alice'), old);

    hold.complete();
    for (var i = 0; i < 500; i++) {
      await tester.pump();
      // Whatever the frame, there is a photo.
      if (expectTile(tester) != old) {
        break;
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    expect(expectTile(tester, name: 'Alicia'), isNot(old));
  });

  testWidgets('the server is asked for the profile only when the settings '
      'show, each time', (tester) async {
    await start(tester, opensSettings: true);
    final session = await start(tester);
    int checks() => session.calls.where((c) => c == 'description me').length;
    Future<void> go(String tab) => openTab(tester, tab);

    expect(checks(), 0);
    await go(strings.settingsTitle);
    expect(checks(), 1);
    await go(strings.chatListTitle);
    expect(checks(), 1);
    session.emitStatus(const Connected());
    await tester.pumpAndSettle();
    expect(checks(), 1);
    await go(strings.settingsTitle);
    expect(checks(), 2);
  });
}

Finder tabNamed(String name) =>
    find.descendant(of: find.byType(HomeTabBar), matching: find.text(name));

Future<void> openTab(WidgetTester tester, String name) async {
  await tester.tap(tabNamed(name));
  await tester.pumpAndSettle();
}

/// The settings show a photo that is decoded already, and [name]; returns
/// the photo.
ImageProvider<Object> expectTile(WidgetTester tester, {String? name}) {
  final tile = find.byType(SettingsProfileTile);
  if (name != null) {
    expect(
      find.descendant(of: tile, matching: find.text(name)),
      findsOneWidget,
    );
  }
  final avatar = tester.widget<CircleAvatar>(
    find.descendant(of: tile, matching: find.byType(CircleAvatar)),
  );
  expect(avatar.child, isNull);
  // Decoded already: a listener gets the picture at once.
  var decoded = false;
  final image = avatar.backgroundImage!;
  final stream = image.resolve(ImageConfiguration.empty);
  final listener = ImageStreamListener((info, _) {
    decoded = true;
    info.dispose();
  });
  stream
    ..addListener(listener)
    ..removeListener(listener);
  expect(decoded, isTrue);
  return image;
}

/// Decoding takes real time, more on a busy computer.
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 500 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  expect(done(), isTrue);
}

/// Until the photo read ahead is decoded.
Future<void> waitForPhoto(WidgetTester tester) =>
    _until(tester, () => _photoReady(tester));

/// Until the settings show the photo.
Future<void> settlePhoto(WidgetTester tester) => _until(
  tester,
  () => tester
      .widgetList<CircleAvatar>(
        find.descendant(
          of: find.byType(SettingsProfileTile),
          matching: find.byType(CircleAvatar),
        ),
      )
      .any((avatar) => avatar.backgroundImage != null),
);

/// Whether the photo that is read ahead has been decoded.
bool _photoReady(WidgetTester tester) => tester
    .widgetList<RawImage>(
      find.descendant(
        of: find.byType(SettingsProfileWarmUp),
        matching: find.byType(RawImage, skipOffstage: false),
        skipOffstage: false,
      ),
    )
    .any((image) => image.image != null);
