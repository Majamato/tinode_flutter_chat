import 'dart:math';

/// Why the server would refuse a new login. These are Tinode's own rules
/// (its `basic` authenticator): only the shortest length is the server's
/// to set.
enum LoginProblem {
  /// Something other than letters, numbers, dots and underscores, or a dot
  /// or underscore at either end.
  characters,

  /// Fewer characters than the shortest login.
  tooShort,

  /// More than [maxLength] characters.
  tooLong;

  /// The most characters a login may have.
  static const maxLength = 32;

  /// Tinode's shortest login where the server sets none; its pattern takes
  /// no shorter one either way.
  static const _defaultMinLength = 2;

  static final _pattern = RegExp(
    r'^[\p{L}\p{N}](?:[_.\p{L}\p{N}]*[\p{L}\p{N}])?$',
    unicode: true,
  );

  /// The shortest login, given the one the host sets, if any.
  static int minLengthOf(int? hostMinLength) =>
      max(hostMinLength ?? _defaultMinLength, _defaultMinLength);

  /// What is wrong with [login] as a new login, null when nothing is.
  /// Counts Unicode code points, as Tinode does.
  static LoginProblem? of(String login, {int? hostMinLength}) {
    if (!_pattern.hasMatch(login)) {
      return characters;
    }
    final length = login.runes.length;
    if (length < minLengthOf(hostMinLength)) {
      return tooShort;
    }
    return length > maxLength ? tooLong : null;
  }
}
