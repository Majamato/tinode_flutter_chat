import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/shared/domain/delete_for_everyone_limit.dart';

import '../../support/fixtures.dart';

void main() {
  DateTime? until(Object? age) => ServerInfo(
    version: '0.25',
    raw: {'msgDelAge': ?age},
  ).deletableForEveryoneUntil(at(0));

  test('ends a little before the server refuses', () {
    expect(until(600), at(10).subtract(deleteForEveryoneMargin));
    // The server's number has a fraction in some encodings.
    expect(until(600.0), at(10).subtract(deleteForEveryoneMargin));
  });

  test('never ends when the server has no limit', () {
    expect(until(0), isNull);
    expect(until(null), isNull);
  });
}
