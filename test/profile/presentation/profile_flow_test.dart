import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/picked_file.dart';
import 'package:tinode_flutter_chat/src/profile/presentation/profile_screen.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/back_button.dart';
import '../../support/fake_attachment_picker.dart';
import '../../support/fake_tinode_session.dart';
import '../../support/pump_tinode_chat.dart';

const strings = TinodeChatStrings();

void main() {
  late FakeTinodeSession session;
  late FakeAttachmentPicker picker;

  setUp(() {
    session = FakeTinodeSession()
      ..profile = const Profile(name: 'Alice', note: 'Hiking');
    picker = FakeAttachmentPicker(hasCamera: false);
  });

  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<void> openProfile(WidgetTester tester) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      attachmentPicker: picker,
    );
    await tester.tap(find.byType(PopupMenuButton<void>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.profile));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
  }

  testWidgets('from the chat list, back names the chat list', (tester) async {
    await openProfile(tester);
    expect(backLabelled(strings.chatListTitle), findsOneWidget);

    await tester.tap(backButton());
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsNothing);
  });

  testWidgets('edits only the name; the note stays as it was', (tester) async {
    await openProfile(tester);
    expect(find.text('Alice'), findsOneWidget);
    // The photo and the name, nothing else to edit.
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Hiking'), findsNothing);
    expect(find.text(strings.changePassword), findsNothing);
    expect(find.text(strings.deleteAccount), findsNothing);

    await tester.enterText(field(strings.nameField), 'Alicia');
    await tester.tap(find.text(strings.save));
    await tester.pumpAndSettle();

    expect(session.profile?.name, 'Alicia');
    expect(session.profile?.note, 'Hiking');
    expect(find.text(strings.profileSaved), findsOneWidget);
  });

  testWidgets("a newer name from the server fills the field, but doesn't "
      'replace what the user typed', (tester) async {
    await openProfile(tester);

    session
      ..profile = const Profile(name: 'Alix')
      ..emitStatus(const Connected());
    await tester.pumpAndSettle();
    expect(find.text('Alix'), findsOneWidget);

    await tester.enterText(field(strings.nameField), 'Alicia');
    session
      ..profile = const Profile(name: 'Ali')
      ..emitStatus(const Connected());
    await tester.pumpAndSettle();
    expect(find.text('Alicia'), findsOneWidget);
  });

  testWidgets('a new photo from the gallery', (tester) async {
    await openProfile(tester);
    picker.next = pickedFile(
      'me.png',
      pngBytes,
      mimeType: 'image/png',
      isImage: true,
    );

    await tester.tap(find.byTooltip(strings.changePhoto));
    await tester.pumpAndSettle();

    expect(session.profile?.photo?.ref, startsWith('/v0/file/s/'));
    expect(session.profile?.name, 'Alice');
  });

  group('a photo that fails says why:', () {
    Future<void> change(WidgetTester tester) async {
      await openProfile(tester);
      picker.next = pickedFile(
        'me.png',
        pngBytes,
        mimeType: 'image/png',
        isImage: true,
      );
      await tester.tap(find.byTooltip(strings.changePhoto));
      await tester.pumpAndSettle();
      expect(session.profile?.photo, isNull);
    }

    testWidgets('over the limit, with the limit', (tester) async {
      session.serverInfo = const ServerInfo(
        version: '0.25',
        maxFileUploadSize: 4,
      );
      await change(tester);
      expect(find.text(strings.fileTooLargeLimit('4 B')), findsOneWidget);
    });

    testWidgets('the connection cut halfway', (tester) async {
      session.failUpload = const UploadInterruptedException(
        'Broken pipe',
        sent: 1,
        total: 2,
      );
      await change(tester);
      expect(find.text(strings.uploadInterrupted), findsOneWidget);
      expect(find.text(strings.unreachable), findsNothing);
    });

    testWidgets('no server', (tester) async {
      session.failUpload = const ServerUnreachableException('No route');
      await change(tester);
      expect(find.text(strings.unreachable), findsOneWidget);
    });

    testWidgets('no access to the photos', (tester) async {
      picker.failWith = const PickerAccessDeniedException('denied');
      await change(tester);
      expect(find.text(strings.pickerAccessDenied), findsOneWidget);
    });

    testWidgets('a photo that cannot be read', (tester) async {
      picker.failWith = const PhotoUnreadableException('damaged');
      await change(tester);
      expect(find.text(strings.photoUnreadable), findsOneWidget);
    });
  });
}
