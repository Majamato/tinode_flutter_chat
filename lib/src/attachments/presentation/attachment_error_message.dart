import 'package:tinode_flutter_chat/src/attachments/presentation/file_size_label.dart';
import 'package:tinode_flutter_chat/src/shared/domain/chat_failure.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/chat_time_format.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/failure_message.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// The text that explains to the user why a photo, a video or a file could
/// not be sent or set: with the limit it is over, or as [failureMessage]
/// explains any other [error].
String attachmentErrorMessage(TinodeChatStrings strings, Object error) =>
    switch (error) {
      FileTooLargeException(:final limit) => strings.fileTooLargeLimit(
        fileSizeLabel(limit),
      ),
      VideoTooLongException(:final limit) => strings.videoTooLongLimit(
        formatCallDuration(limit),
      ),
      _ => failureMessage(strings, ChatFailure.of(error)),
    };
