import 'package:flutter/widgets.dart';

/// [photo] decoded for an avatar: at most [avatarPhotoSide] px a side,
/// instead of up to 2048 px, which takes 16 MB of memory and a while.
///
/// One size for every avatar, so that they share the decoded picture: a
/// photo already on screen shows at once in the next screen's avatar.
ImageProvider<Object> avatarPhotoImage(ImageProvider<Object> photo) =>
    ResizeImage(
      photo,
      width: avatarPhotoSide,
      height: avatarPhotoSide,
      policy: ResizeImagePolicy.fit,
    );

/// Enough for the largest avatar, a call's, also with a photo that isn't
/// square.
const avatarPhotoSide = 640;
