import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What just happened is told with `ChatNotices`, never a snack bar of one's
/// own (docs/widgets.md).
void main() {
  test('only the notices show a snack bar', () {
    final snackBar = RegExp(r'(?<![A-Za-z_])(SnackBar|showSnackBar)\(');
    final users = [
      for (final file in Directory('lib/src').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            snackBar.hasMatch(file.readAsStringSync()))
          file.path,
    ];

    expect(users, ['lib/src/shared/presentation/notice/chat_notices.dart']);
  });
}
