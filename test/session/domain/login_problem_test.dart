import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/src/session/domain/login_problem.dart';

void main() {
  test('takes letters of any language, numbers, dots and underscores', () {
    for (final login in ['ana', 'Ana.Maria_2', '2ana', 'josé', 'ñandú', '安娜']) {
      expect(LoginProblem.of(login), isNull, reason: login);
    }
  });

  test('refuses other characters, and a dot or underscore at an end', () {
    for (final login in [
      'ana maria',
      'ana-maria',
      'ana@example.com',
      'ana😀',
      '.ana',
      'ana.',
      '_ana',
      'ana_',
      '',
    ]) {
      expect(LoginProblem.of(login), LoginProblem.characters, reason: login);
    }
  });

  test("refuses one shorter than the host's minimum, or than Tinode's", () {
    expect(LoginProblem.of('ana', hostMinLength: 4), LoginProblem.tooShort);
    expect(LoginProblem.of('anna', hostMinLength: 4), isNull);
    expect(LoginProblem.of('a'), LoginProblem.tooShort);
    expect(LoginProblem.of('a', hostMinLength: 1), LoginProblem.tooShort);
    expect(LoginProblem.minLengthOf(null), 2);
    expect(LoginProblem.minLengthOf(4), 4);
  });

  test('refuses more than 32 characters, counted as code points', () {
    expect(LoginProblem.of('a' * 32), isNull);
    expect(LoginProblem.of('a' * 33), LoginProblem.tooLong);
    // Two UTF-16 units each, one code point.
    expect(LoginProblem.of('𝐚' * 32), isNull);
  });
}
