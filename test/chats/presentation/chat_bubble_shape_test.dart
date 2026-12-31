import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_dart_client/tinode_dart_client.dart';
import 'package:tinode_flutter_chat/src/chats/domain/call_record.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/bubble_footer.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/bubble_frame.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/call_bubble_content.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/chat_wallpaper.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/composer_dock.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/message_status_icon.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/wallpaper_fade.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/edge_fade.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

import '../../support/fake_tinode_session.dart';
import '../../support/fixtures.dart';
import '../../support/pump_tinode_chat.dart';

void main() {
  late FakeTinodeSession session;

  setUp(() {
    session = FakeTinodeSession(
      chats: [chat(bob, name: 'Bob', lastSeq: 6, read: 6)],
      histories: {
        bob: [
          message(bob, 1, text: 'one'),
          message(bob, 2, text: 'two'),
          message(bob, 3, text: 'three'),
          message(bob, 4, from: alice, text: 'mine'),
          message(bob, 5, from: alice, text: 'again'),
          DataMessage(
            topic: bob,
            seq: 6,
            from: alice,
            time: at(6),
            head: const MessageHead(
              callState: CallState.missed,
              audioOnly: true,
            ),
            content: const PlainText(' '),
          ),
        ],
      },
    );
  });

  Future<void> openBob(WidgetTester tester, {ThemeData? theme}) async {
    await pumpTinodeChat(
      tester,
      session,
      credentials: TinodeCredentials.token(session.token),
      theme: theme ?? TinodeChatTheme.materialTheme(),
    );
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
  }

  BorderRadius cornersOf(WidgetTester tester, Finder content) {
    final box = tester.widget<Container>(
      find
          .descendant(
            of: find.ancestor(of: content, matching: find.byType(BubbleFrame)),
            matching: find.byType(Container),
          )
          .first,
    );
    return (box.decoration! as BoxDecoration).borderRadius!.resolve(
      TextDirection.ltr,
    );
  }

  testWidgets("a run's bubbles are tighter where they meet, on their side", (
    tester,
  ) async {
    await openBob(tester);
    final theme = TinodeChatTheme.fromPalette(TinodeChatPalette.neutral);
    final round = Radius.circular(theme.bubbleRadius);
    final tight = Radius.circular(theme.joinedBubbleRadius!);
    expect(tight, isNot(round));

    BorderRadius corners(Radius top, Radius bottom, {required bool own}) => own
        ? BorderRadius.only(
            topLeft: round,
            bottomLeft: round,
            topRight: top,
            bottomRight: bottom,
          )
        : BorderRadius.only(
            topRight: round,
            bottomRight: round,
            topLeft: top,
            bottomLeft: bottom,
          );
    for (final (text, expected) in [
      ('one', corners(round, tight, own: false)),
      ('two', corners(tight, tight, own: false)),
      ('three', corners(tight, round, own: false)),
      ('mine', corners(round, tight, own: true)),
      ('again', corners(tight, tight, own: true)),
    ]) {
      expect(cornersOf(tester, find.text(text)), expected, reason: text);
    }
  });

  testWidgets('the tail leaves the side of its bubble, level with its '
      'bottom, and stays on the screen', (tester) async {
    await openBob(tester);
    final screen = tester.getRect(find.byType(ChatWallpaper));
    final tails = find.byType(BubbleTail);
    expect(tails, findsNWidgets(2));
    for (final tail in tails.evaluate()) {
      final widget = tail.widget as BubbleTail;
      final rect = tester.getRect(find.byWidget(widget));
      expect(widget.curved, isTrue);
      expect(rect.left, greaterThanOrEqualTo(screen.left));
      expect(rect.right, lessThanOrEqualTo(screen.right));
      final bubble = tester.getRect(
        find
            .ancestor(of: find.byWidget(widget), matching: find.byType(Stack))
            .first,
      );
      expect(rect.bottom, bubble.bottom);
      expect(
        widget.own ? rect.right - bubble.right : bubble.left - rect.left,
        BubbleTail.sideOverhang,
      );
    }
  });

  testWidgets('every message keeps its time, and the own ones their ticks', (
    tester,
  ) async {
    await openBob(tester);
    expect(find.byType(BubbleFooter), findsNWidgets(6));
    expect(find.byType(MessageStatusIcon), findsNWidgets(3));
  });

  testWidgets("a call's time shares the line of how it went", (tester) async {
    await openBob(tester);
    final call = find.byType(CallBubbleContent);
    final status = tester.getRect(
      find.descendant(of: call, matching: find.text('No answer')),
    );
    final time = tester.getRect(
      find.descendant(of: call, matching: find.byType(BubbleFooter)),
    );
    expect(time.left, greaterThan(status.right));
    expect(time.top, lessThan(status.bottom));
    expect(time.right, tester.getRect(call).right);
  });

  testWidgets("a call's time goes below where it doesn't fit", (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 150,
            child: CallBubbleContent(
              call: CallRecord(state: CallState.missed),
              outgoing: true,
              color: Colors.black,
              footer: SizedBox(key: Key('time'), width: 70, height: 14),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byKey(const Key('time'))).top,
      greaterThanOrEqualTo(tester.getRect(find.text('No answer')).bottom),
    );
  });

  group('the wallpaper', () {
    Finder drawn() => find.descendant(
      of: find.byType(ChatWallpaper),
      matching: find.byType(RawImage),
    );

    testWidgets('is drawn, and the messages fade into it', (tester) async {
      await openBob(tester);
      expect(drawn(), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(WallpaperFade),
          matching: find.byType(ShaderMask),
        ),
        findsOneWidget,
      );
      // The bars add no color of their own.
      final fade = tester.widget<EdgeFade>(
        find.descendant(
          of: find.byType(ComposerDock),
          matching: find.byType(EdgeFade),
        ),
      );
      expect(fade.color.a, 0);
    });

    testWidgets('is flat for a host that sets its color', (tester) async {
      final theme = TinodeChatTheme.materialTheme();
      await openBob(
        tester,
        theme: theme.copyWith(
          extensions: [
            theme.extension<TinodeChatTheme>()!.copyWith(
              wallpaperColor: Colors.amber,
            ),
          ],
        ),
      );
      expect(drawn(), findsNothing);
      expect(
        tester
            .widget<ColoredBox>(
              find.descendant(
                of: find.byType(ChatWallpaper),
                matching: find.byType(ColoredBox),
              ),
            )
            .color,
        Colors.amber,
      );
      expect(
        find.descendant(
          of: find.byType(WallpaperFade),
          matching: find.byType(ShaderMask),
        ),
        findsNothing,
      );
      final fade = tester.widget<EdgeFade>(
        find.descendant(
          of: find.byType(ComposerDock),
          matching: find.byType(EdgeFade),
        ),
      );
      expect(fade.color, Colors.amber);
    });

    testWidgets('is drawn again when the theme changes', (tester) async {
      Future<Object?> pictureIn(Brightness brightness) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: TinodeChatTheme.materialTheme(brightness: brightness),
            home: const ChatWallpaper(),
          ),
        );
        await tester.pumpAndSettle();
        return tester.widget<RawImage>(find.byType(RawImage)).image;
      }

      final light = await pictureIn(Brightness.light);
      expect(await pictureIn(Brightness.light), same(light));
      expect(await pictureIn(Brightness.dark), isNot(same(light)));
      expect(tester.takeException(), isNull);
    });
  });
}
