import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/notice/chat_notice.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/notice/chat_notices.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/chat_theme_scope.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

/// WCAG's contrast ratio of [a] on [b].
double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  const icons = TinodeChatIcons();

  /// A page that shows notices, and the way to show them.
  Future<ChatNotices> pump(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool reduceMotion = false,
  }) async {
    late ChatNotices notices;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinodeChatTheme.materialTheme(brightness: brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
        home: ChatThemeScope(
          child: Scaffold(
            body: Builder(
              builder: (context) {
                notices = ChatNotices.of(context);
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    return notices;
  }

  Color? markOf(WidgetTester tester, IconData icon) {
    final mark = tester.widget<Container>(
      find
          .ancestor(of: find.byIcon(icon), matching: find.byType(Container))
          .first,
    );
    return (mark.decoration! as BoxDecoration).color;
  }

  /// The drawn capsule, not the full-width row it is centred in.
  Rect capsule(WidgetTester tester) => tester.getRect(
    find
        .descendant(
          of: find.byType(ChatNotice),
          matching: find.byType(Container),
        )
        .first,
  );

  for (final brightness in Brightness.values) {
    testWidgets('success and failure have their own mark, ${brightness.name}', (
      tester,
    ) async {
      final notices = await pump(tester, brightness: brightness);
      final theme = TinodeChatTheme.materialTheme(brightness: brightness);
      final chat = theme.extension<TinodeChatTheme>()!;

      notices.success('Saved.');
      await tester.pumpAndSettle();
      expect(find.text('Saved.'), findsOneWidget);
      expect(markOf(tester, icons.picked), chat.actionColor);

      notices.failure('Failed.');
      await tester.pumpAndSettle();
      expect(markOf(tester, icons.problem), theme.colorScheme.error);
      expect(
        _contrast(theme.colorScheme.onError, theme.colorScheme.error),
        greaterThan(4.5),
      );
    });
  }

  testWidgets('it is as wide as its text, centred over the bottom', (
    tester,
  ) async {
    final notices = await pump(tester);
    notices.success('Saved.');
    await tester.pumpAndSettle();

    final screen = tester.getRect(find.byType(Scaffold));
    final rect = capsule(tester);
    expect(rect.width, lessThan(screen.width / 2));
    expect(rect.height, 44);
    expect(rect.center.dx, moreOrLessEquals(screen.center.dx));
    expect(rect.bottom, screen.bottom - 12);
  });

  testWidgets('a long text wraps, also at twice the size', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final notices = await pump(tester, textScale: 2);
    notices.failure('No app on this device opens this file. Try another one.');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final rect = capsule(tester);
    expect(rect.left, greaterThanOrEqualTo(16));
    expect(rect.right, lessThanOrEqualTo(304));
    expect(rect.height, greaterThan(80));
  });

  testWidgets('a new notice replaces the last at once', (tester) async {
    final notices = await pump(tester);
    notices
      ..success('First.')
      ..failure('Second.');
    await tester.pumpAndSettle();
    expect(find.text('First.'), findsNothing);
    expect(find.text('Second.'), findsOneWidget);

    notices.success('Third.');
    await tester.pump();
    expect(find.text('Second.'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Third.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byType(ChatNotice), findsNothing);
  });

  testWidgets('a success leaves after 3 s, a failure after 5', (tester) async {
    final notices = await pump(tester);
    for (final (show, seconds) in [
      (notices.success, 3),
      (notices.failure, 5),
    ]) {
      show('News.');
      await tester.pumpAndSettle();
      await tester.pump(Duration(milliseconds: seconds * 1000 - 500));
      await tester.pumpAndSettle();
      expect(find.text('News.'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('News.'), findsNothing);
    }
  });

  testWidgets('it rises into place; with Reduce motion it only fades', (
    tester,
  ) async {
    for (final reduceMotion in [false, true]) {
      final notices = await pump(tester, reduceMotion: reduceMotion);
      notices.success('Saved.');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      final start = capsule(tester);
      await tester.pumpAndSettle();
      final end = capsule(tester);

      expect(start, reduceMotion ? end : isNot(end));
      if (!reduceMotion) {
        expect(start.center.dy, greaterThan(end.center.dy));
      }
      ScaffoldMessenger.of(
        tester.element(find.byType(ChatNotice)),
      ).removeCurrentSnackBar();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a swipe down dismisses it', (tester) async {
    final notices = await pump(tester);
    notices.success('Saved.');
    await tester.pumpAndSettle();

    await tester.fling(find.text('Saved.'), const Offset(0, 100), 1000);
    await tester.pumpAndSettle();
    expect(find.byType(ChatNotice), findsNothing);
  });

  testWidgets('it is announced to screen readers', (tester) async {
    final notices = await pump(tester);
    notices.success('Saved.');
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.text('Saved.')),
      isSemantics(label: 'Saved.', isLiveRegion: true),
    );
  });
}
