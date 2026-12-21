import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

void main() {
  const english = TinodeChatStrings();
  const spanish = TinodeChatStrings.es();
  const french = TinodeChatStrings.fr();

  group('forLocale', () {
    for (final (locale, expected, name) in [
      (const Locale('en'), english, 'English'),
      (const Locale('es'), spanish, 'Spanish'),
      (const Locale('es', 'MX'), spanish, 'Spanish'),
      (const Locale('fr'), french, 'French'),
      (const Locale('fr', 'CA'), french, 'French'),
      (const Locale('de'), english, 'English'),
    ]) {
      test('$locale gets the $name texts', () {
        expect(TinodeChatStrings.forLocale(locale), same(expected));
      });
    }
  });

  test('supportedLocales lists the built-in languages', () {
    expect(TinodeChatStrings.supportedLocales.map((l) => l.languageCode), [
      'en',
      'es',
      'fr',
    ]);
  });

  test('a language constructor keeps the texts it is not given', () {
    const custom = TinodeChatStrings.es(chatListTitle: 'Mis chats');

    expect(custom.chatListTitle, 'Mis chats');
    expect(custom.logOut, spanish.logOut);
  });

  test('every language says how long a new password must be', () {
    expect(english.minLengthHelper(12), 'At least 12 characters');
    expect(english.minLengthHelper(1), 'At least 1 character');
    expect(spanish.minLengthHelper(12), 'Al menos 12 caracteres');
    expect(spanish.minLengthHelper(1), 'Al menos 1 carácter');
    expect(french.minLengthHelper(12), 'Au moins 12 caractères');
    expect(french.minLengthHelper(1), 'Au moins 1 caractère');
  });

  test('every language says how long a login may be', () {
    expect(english.maxLengthError(32), 'At most 32 characters');
    expect(spanish.maxLengthError(32), 'Como máximo 32 caracteres');
    expect(french.maxLengthError(32), 'Au plus 32 caractères');
  });

  group('Spanish', () {
    test('names people', () {
      expect(spanish.typingOne('Ana'), 'Ana está escribiendo…');
      expect(spanish.typingTwo('Ana', 'Luis'), 'Ana y Luis están escribiendo…');
      expect(spanish.removeMemberConfirmTitle('Ana'), '¿Quitar a Ana?');
    });

    test('counts', () {
      expect(spanish.unreadCount(1), '1 sin leer');
      expect(spanish.unreadCount(5), '5 sin leer');
      expect(spanish.typingMany(3), '3 personas están escribiendo…');
    });
  });

  group('French', () {
    test('names people', () {
      expect(french.typingOne('Léa'), 'Léa écrit…');
      expect(french.typingTwo('Léa', 'Hugo'), 'Léa et Hugo écrivent…');
      expect(french.removeMemberConfirmTitle('Léa'), 'Retirer Léa ?');
    });

    test('counts zero and one in the singular', () {
      expect(french.unreadCount(0), '0 non lu');
      expect(french.unreadCount(1), '1 non lu');
      expect(french.unreadCount(2), '2 non lus');
    });
  });

  group('of', () {
    Future<TinodeChatStrings> stringsUnder(
      WidgetTester tester,
      Locale locale,
    ) async {
      late TinodeChatStrings strings;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: TinodeChatStrings.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Builder(
            builder: (context) {
              strings = TinodeChatStrings.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      return strings;
    }

    testWidgets('outside a TinodeChat follows the app locale', (tester) async {
      expect(await stringsUnder(tester, const Locale('es')), same(spanish));
      expect(await stringsUnder(tester, const Locale('fr')), same(french));
      expect(await stringsUnder(tester, const Locale('en')), same(english));
    });

    testWidgets('an unsupported app locale falls back to English', (
      tester,
    ) async {
      expect(await stringsUnder(tester, const Locale('de')), same(english));
    });
  });
}
