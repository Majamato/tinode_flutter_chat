import 'package:tinode_flutter_chat/src/shared/domain/value_object.dart';

/// The message the user is editing in the composer.
final class EditedMessage with ValueObject {
  const EditedMessage({required this.seq, required this.text});

  final int seq;

  /// Its text before this edit.
  final String text;

  @override
  List<Object?> get props => [seq, text];
}
