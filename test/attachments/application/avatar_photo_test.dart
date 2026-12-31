import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/src/attachments/application/avatar_photo.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/picked_file.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/tinode_attachment_limits.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

import '../../support/fake_attachment_picker.dart';
import '../../support/fake_media_compressor.dart';

void main() {
  late FakeMediaCompressor compressor;

  setUp(() => compressor = FakeMediaCompressor());

  AvatarPhotoPreparer preparer({bool compresses = true, int? limit}) =>
      AvatarPhotoPreparer(
        compresses ? compressor : null,
        const TinodeAttachmentLimits(),
        () => limit,
      );

  final png = pickedFile(
    'me.png',
    pngBytes,
    mimeType: 'image/png',
    isImage: true,
  );

  test('a photo becomes a JPEG, read as often as asked', () async {
    final photo = await preparer().prepare(png);

    expect(compressor.calls, ['image ${pngBytes.length}']);
    expect(
      (photo.name, photo.mimeType, photo.isImage, photo.length),
      ('me.jpg', 'image/jpeg', true, pngBytes.length),
    );
    for (var i = 0; i < 2; i++) {
      expect(await photo.openRead().expand((b) => b).toList(), pngBytes);
    }
  });

  test('a GIF keeps its motion', () async {
    final gif = pickedFile(
      'me.gif',
      [1, 2],
      mimeType: 'image/gif',
      isImage: true,
    );
    expect(await preparer().prepare(gif), same(gif));
    expect(compressor.calls, isEmpty);
  });

  test('without a compressor a photo goes as picked', () async {
    expect(await preparer(compresses: false).prepare(png), same(png));
  });

  test('one over the limit even so is refused, naming the limit', () async {
    await expectLater(
      preparer(limit: 4).prepare(png),
      throwsA(isA<FileTooLargeException>().having((e) => e.limit, 'limit', 4)),
    );
    await expectLater(
      preparer(compresses: false, limit: 4).prepare(png),
      throwsA(isA<FileTooLargeException>()),
    );
  });

  test('one that cannot be decoded is unreadable', () async {
    compressor.failure = Exception('decode_failed');
    await expectLater(
      preparer().prepare(png),
      throwsA(
        isA<PhotoUnreadableException>().having(
          (e) => e.reason,
          'reason',
          contains('decode_failed'),
        ),
      ),
    );
  });

  test('one that comes out empty is unreadable', () async {
    final empty = pickedFile('a.png', [], mimeType: 'image/png', isImage: true);
    await expectLater(
      preparer().prepare(empty),
      throwsA(isA<PhotoUnreadableException>()),
    );
  });
}
