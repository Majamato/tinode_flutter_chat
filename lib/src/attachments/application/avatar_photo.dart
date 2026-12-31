import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tinode_flutter_chat/src/attachments/application/attachment_inputs.dart';
import 'package:tinode_flutter_chat/src/attachments/data/media_compressor.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/image_size.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/local_file.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/picked_file.dart';
import 'package:tinode_flutter_chat/src/attachments/domain/tinode_attachment_limits.dart';
import 'package:tinode_flutter_chat/src/session/application/active_session.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';

part 'avatar_photo.g.dart';

/// Makes a photo picked for a profile or a group ready to upload.
@Riverpod(keepAlive: true)
AvatarPhotoPreparer avatarPhotoPreparer(Ref ref) => AvatarPhotoPreparer(
  ref.watch(mediaCompressorProvider),
  ref.watch(tinodeAttachmentLimitsProvider),
  () => ref.read(activeSessionProvider)?.serverInfo.maxFileUploadSize,
);

/// Shrinks a profile's or a group's photo as the chat does its own: to a
/// JPEG within the [TinodeAttachmentLimits]. The picker can't be relied on
/// for that: on iOS it hands a PNG back as a PNG whatever the quality
/// asked, over 9 MB for one screen in 16-bit colour.
final class AvatarPhotoPreparer {
  const AvatarPhotoPreparer(this._compressor, this._limits, this._serverLimit);

  final MediaCompressor? _compressor;
  final TinodeAttachmentLimits _limits;
  final int? Function() _serverLimit;

  /// [photo] ready to upload. A GIF stays as it is, to keep its motion, as
  /// does any photo where there is no compressor (desktops). Throws
  /// [PhotoUnreadableException] when it can't be decoded, and
  /// [FileTooLargeException] when it is over the server's limit even so.
  Future<PickedFile> prepare(PickedFile photo) async {
    final compressor = _compressor;
    final ready = compressor == null || photo.mimeType == 'image/gif'
        ? photo
        : await _compress(compressor, photo);
    if (_serverLimit() case final limit? when ready.length > limit) {
      throw FileTooLargeException(limit);
    }
    return ready;
  }

  Future<PickedFile> _compress(
    MediaCompressor compressor,
    PickedFile photo,
  ) async {
    final Uint8List bytes;
    try {
      final size = imageSizeOf(
        await _bytesOf(photo.openRead(), atLeast: imageHeaderLength),
      );
      final output = await compressor.compressImage(
        switch (photo.path) {
          final path? => LocalFile.atPath(path, length: photo.length),
          null => LocalFile.inMemory(await _bytesOf(photo.openRead())),
        },
        _limits,
        width: size?.width,
        height: size?.height,
      );
      try {
        bytes = await _bytesOf(output.openRead());
      } finally {
        await output.delete();
      }
    } on Object catch (e, stackTrace) {
      Error.throwWithStackTrace(
        PhotoUnreadableException(e.toString()),
        stackTrace,
      );
    }
    if (bytes.isEmpty) {
      throw const PhotoUnreadableException('It came out empty.');
    }
    final dot = photo.name.lastIndexOf('.');
    return PickedFile(
      name: '${dot > 0 ? photo.name.substring(0, dot) : photo.name}.jpg',
      length: bytes.length,
      openRead: () => Stream.value(bytes),
      mimeType: 'image/jpeg',
      isImage: true,
    );
  }

  /// What [stream] brings: all of it, or [atLeast] so many bytes.
  static Future<Uint8List> _bytesOf(
    Stream<List<int>> stream, {
    int? atLeast,
  }) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      bytes.add(chunk);
      if (atLeast != null && bytes.length >= atLeast) {
        break;
      }
    }
    return bytes.takeBytes();
  }
}
