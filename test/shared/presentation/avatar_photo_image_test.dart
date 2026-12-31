import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/avatar_photo_image.dart';

Future<Uint8List> _png(int width, int height) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(const Color(0xFF336699), BlendMode.src);
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

Future<(int, int)> _decodedSize(ImageProvider<Object> provider) {
  final size = Completer<(int, int)>();
  provider
      .resolve(ImageConfiguration.empty)
      .addListener(
        ImageStreamListener((info, _) {
          size.complete((info.image.width, info.image.height));
          info.dispose();
        }, onError: size.completeError),
      );
  return size.future;
}

void main() {
  for (final (name, width, height, expected) in [
    ('a large photo is decoded smaller', 1280, 1280, (640, 640)),
    ('a tall one keeps its shape', 960, 1280, (480, 640)),
    ('a small one stays as it is', 60, 60, (60, 60)),
  ]) {
    testWidgets(name, (tester) async {
      final size = await tester.runAsync(
        () async => _decodedSize(
          avatarPhotoImage(MemoryImage(await _png(width, height))),
        ),
      );
      expect(size, expected);
    });
  }
}
