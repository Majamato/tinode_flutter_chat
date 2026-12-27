import 'package:tinode_flutter_chat/src/shared/domain/value_object.dart';

/// The names of the user's 1:1 chats, by topic: who may call them.
final class CallerNames with ValueObject {
  const CallerNames(this.byTopic);

  final Map<String, String> byTopic;

  @override
  List<Object?> get props => [byTopic];
}
