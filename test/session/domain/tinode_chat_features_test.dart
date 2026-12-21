import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

void main() {
  test('automatic offers the reset only where email is required', () {
    const features = TinodeChatFeatures();
    expect(features.signUp, isTrue);
    expect(features.signUpEmail, isTrue);
    expect(features.offersPasswordReset(const ['email']), isTrue);
    expect(features.offersPasswordReset(const []), isFalse);
    expect(features.offersPasswordReset(const ['tel']), isFalse);
  });

  test('always and never ignore the server', () {
    const always = TinodeChatFeatures(passwordReset: PasswordResetMode.always);
    const never = TinodeChatFeatures(passwordReset: PasswordResetMode.never);
    expect(always.offersPasswordReset(const []), isTrue);
    expect(never.offersPasswordReset(const ['email']), isFalse);
  });

  test('switching off the sign-up email makes other features', () {
    expect(
      const TinodeChatFeatures(signUpEmail: false),
      isNot(const TinodeChatFeatures()),
    );
  });

  test('any new password is allowed until the host sets a minimum', () {
    const features = TinodeChatFeatures();
    expect(features.minPasswordLength, isNull);
    expect(features.allowsNewPassword(''), isTrue);
    expect(
      const TinodeChatFeatures(minPasswordLength: 12),
      isNot(const TinodeChatFeatures()),
    );
  });

  test('a shortest login makes other features', () {
    expect(const TinodeChatFeatures().minLoginLength, isNull);
    expect(
      const TinodeChatFeatures(minLoginLength: 4),
      isNot(const TinodeChatFeatures()),
    );
  });

  test('counts code points of a new password, as Tinode does', () {
    const features = TinodeChatFeatures(minPasswordLength: 4);
    expect(features.allowsNewPassword('abc'), isFalse);
    expect(features.allowsNewPassword('abcd'), isTrue);
    // Two UTF-16 units each, one code point.
    expect(features.allowsNewPassword('😀😀😀'), isFalse);
    expect(features.allowsNewPassword('😀😀😀😀'), isTrue);
  });

  test('presence is on by default', () {
    expect(const TinodeChatFeatures().presence, isTrue);
    expect(
      const TinodeChatFeatures(presence: false),
      isNot(const TinodeChatFeatures()),
    );
  });
}
