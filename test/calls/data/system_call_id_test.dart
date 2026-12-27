import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/src/calls/data/system_call_id.dart';

void main() {
  test('names a call the same wherever it is made', () {
    expect(systemCallId('usrBob', 4), systemCallId('usrBob', 4));
    expect(systemCallId('usrBob', 4), isNot(systemCallId('usrBob', 5)));
    expect(systemCallId('usrBob', 4), isNot(systemCallId('usrCarol', 4)));
  });

  test('stays the same: iOS apps make it in Swift too, for call pushes', () {
    expect(systemCallId('usrBob', 4), 'cb90f83b-3fbc-5b5c-ad5f-07d283fa6253');
  });

  test('is a version 5 UUID', () {
    expect(
      systemCallId('usrBob', 4),
      matches(
        RegExp(
          '^[0-9a-f]{8}-[0-9a-f]{4}-5[0-9a-f]{3}-[89ab][0-9a-f]{3}-'
          r'[0-9a-f]{12}$',
        ),
      ),
    );
  });
}
