import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart'
    hide PickedFile;
import 'package:tinode_flutter_chat/src/attachments/data/attachment_picker.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/picked_file.dart';

/// An image picker whose every pick fails with a plugin's [code].
final class _FailingPicker extends ImagePickerPlatform {
  _FailingPicker(this.code);

  final String code;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => throw PlatformException(code: code, message: 'why');
}

void main() {
  late ImagePickerPlatform before;

  setUp(() => before = ImagePickerPlatform.instance);
  tearDown(() => ImagePickerPlatform.instance = before);

  test('on Android, photos and videos come from the photo picker', () {
    final android = ImagePickerAndroid();
    ImagePickerPlatform.instance = android;
    expect(android.useAndroidPhotoPicker, isFalse);

    PluginAttachmentPicker();

    expect(android.useAndroidPhotoPicker, isTrue);
  });

  test("the plugin's refusals say what they are", () async {
    Future<PickedFile?> failing(String code) {
      ImagePickerPlatform.instance = _FailingPicker(code);
      return PluginAttachmentPicker().pick(AttachmentSource.gallery);
    }

    for (final code in [
      'camera_access_denied',
      'camera_access_restricted',
      'photo_access_denied',
      'photo_access_restricted',
    ]) {
      await expectLater(
        failing(code),
        throwsA(isA<PickerAccessDeniedException>()),
        reason: code,
      );
    }
    await expectLater(
      failing('invalid_image'),
      throwsA(isA<PhotoUnreadableException>()),
    );
    await expectLater(
      failing('multiple_request'),
      throwsA(isA<PlatformException>()),
    );
  });
}
