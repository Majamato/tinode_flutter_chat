/// What a notice tells the user: how it looks and how long it stays.
enum ChatNoticeKind {
  /// Something the user asked for is done.
  success(Duration(seconds: 3)),

  /// Something went wrong. It stays longer, as it is news to read.
  failure(Duration(seconds: 5));

  const ChatNoticeKind(this.duration);

  final Duration duration;
}
