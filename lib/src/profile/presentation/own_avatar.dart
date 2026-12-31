import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/attachments/application/attachment_file.dart';
import 'package:tinode_flutter_chat/src/attachments/presentation/local_image.dart';
import 'package:tinode_flutter_chat/src/shared/domain/avatar_image.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/avatar_photo_image.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/profile_avatar.dart';

/// The user's own photo in a circle, or their initials. A new [photo] takes
/// the place of the old one only once it is decoded, so the circle is never
/// empty in between; other people's avatars don't, as a row can pass from
/// one person to another. Watches the photo's file when given by ref.
class OwnAvatar extends ConsumerStatefulWidget {
  const OwnAvatar({
    required this.initials,
    required this.photo,
    required this.radius,
    super.key,
  });

  final String initials;
  final AvatarImage? photo;
  final double radius;

  @override
  ConsumerState<OwnAvatar> createState() => _OwnAvatarState();
}

class _OwnAvatarState extends ConsumerState<OwnAvatar> {
  /// The decoded photo that shows.
  ImageProvider<Object>? _ready;

  /// The latest photo asked for, and what tells when it is decoded.
  ImageProvider<Object>? _wanted;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }

  void _stopListening() {
    if (_listener case final listener?) {
      _stream?.removeListener(listener);
    }
    _stream = null;
    _listener = null;
  }

  /// Called while building: a picture in memory already is ready at once.
  void _decode(ImageProvider<Object>? image) {
    if (image == _wanted) {
      return;
    }
    _wanted = image;
    final (oldStream, oldListener) = (_stream, _listener);
    if (image != null) {
      var building = true;
      final listener = ImageStreamListener(
        (info, _) {
          info.dispose();
          if (image != _wanted || image == _ready) {
            return;
          }
          _ready = image;
          if (!building) {
            setState(() {});
          }
        },
        // The old photo, or the initials, stay.
        onError: (_, _) {},
      );
      _listener = listener;
      _stream = image.resolve(createLocalImageConfiguration(context))
        ..addListener(listener);
      building = false;
    } else {
      _stream = null;
      _listener = null;
    }
    if (oldListener != null) {
      oldStream?.removeListener(oldListener);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photo;
    if (photo == null) {
      _decode(null);
      _ready = null;
    } else {
      final image = switch (photo) {
        AvatarImage(:final bytes?) => MemoryImage(bytes),
        AvatarImage(ref: final photoRef?) => switch (ref
            .watch(attachmentFileProvider(photoRef))
            .value) {
          final file? => localImage(file),
          null => null,
        },
        _ => null,
      };
      if (image != null) {
        _decode(avatarPhotoImage(image));
      }
    }
    return switch (_ready) {
      final ready? => CircleAvatar(
        radius: widget.radius,
        backgroundImage: ready,
      ),
      null => ProfileAvatar(initials: widget.initials, radius: widget.radius),
    };
  }
}
