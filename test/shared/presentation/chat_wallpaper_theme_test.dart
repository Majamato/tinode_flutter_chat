import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/chat_tones.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/oklch.dart';
import 'package:tinode_flutter_chat/tinode_flutter_chat.dart';

const _white = Color(0xFFFFFFFF);

/// A palette of each hue around the wheel, and two brands without one.
final _palettes = <String, TinodeChatPalette>{
  'neutral': TinodeChatPalette.neutral,
  'black': _palette(const Color(0xFF101010)),
  'grey': _palette(const Color(0xFF6B6B6B)),
  for (var hue = 0; hue < 360; hue += 20)
    'hue $hue': _palette(Oklch(0.45, 0.17, hue.toDouble()).toColor()),
};

TinodeChatPalette _palette(Color primary) => TinodeChatPalette(
  primary: primary,
  night: primary,
  bright: primary,
  accent: const Color(0xFFFF9A3D),
  soft: _white,
  ink: primary,
  onDark: _white,
  deep: primary,
  scene: primary,
);

List<Color> _glows(TinodeWallpaper wallpaper) => [
  wallpaper.base,
  wallpaper.topRight,
  wallpaper.left,
  wallpaper.bottomRight,
  Color.alphaBlend(wallpaper.bottomRightEdge, wallpaper.base),
];

void main() {
  void inEveryPalette(
    void Function(TinodeChatTheme theme, Brightness brightness, String reason)
    check,
  ) {
    for (final MapEntry(key: name, value: palette) in _palettes.entries) {
      for (final brightness in Brightness.values) {
        check(
          TinodeChatTheme.fromPalette(palette, brightness: brightness),
          brightness,
          '$name ${brightness.name}',
        );
      }
    }
  }

  test('every bubble is lighter than the whole light wallpaper', () {
    inEveryPalette((theme, brightness, reason) {
      if (brightness == Brightness.dark) {
        return;
      }
      for (final glow in _glows(theme.wallpaper!)) {
        for (final bubble in [theme.ownBubbleColor, theme.peerBubbleColor]) {
          expect(
            bubble.computeLuminance(),
            greaterThan(glow.computeLuminance()),
            reason: reason,
          );
        }
      }
    });
  });

  test('what is written on a bubble passes 4.5:1', () {
    inEveryPalette((theme, brightness, reason) {
      final own = theme.ownBubbleColor;
      final peer = theme.peerBubbleColor;
      for (final (name, text, bubble) in [
        ('own text', theme.onOwnBubbleColor, own),
        ('own failed call', theme.ownFailedColor!, own),
        ('peer text', theme.onPeerBubbleColor, peer),
        ('peer time', theme.peerMetaColor, peer),
        ('peer failed call', theme.peerFailedColor!, peer),
        ('play icon', theme.onActionColor, theme.peerAccentColor!),
      ]) {
        expect(
          ChatTones.contrast(text, bubble),
          greaterThanOrEqualTo(4.5),
          reason: '$reason $name',
        );
      }
      // White itself is the most a palette's `night` can give.
      final most = ChatTones.contrast(theme.onOwnBubbleColor, own);
      expect(
        ChatTones.contrast(Color.alphaBlend(theme.ownMetaColor, own), own),
        greaterThanOrEqualTo(most < 4.5 ? most : 4.5),
        reason: '$reason own time',
      );
    });
  });

  test('the date reads anywhere on the wallpaper', () {
    inEveryPalette((theme, _, reason) {
      for (final glow in _glows(theme.wallpaper!)) {
        final chip = Color.alphaBlend(theme.dateChipColor, glow);
        expect(
          ChatTones.contrast(_white, chip),
          greaterThanOrEqualTo(4.5),
          reason: reason,
        );
      }
    });
  });

  test('a brand without a hue gets a wallpaper without one', () {
    final base = TinodeChatTheme.fromPalette(
      _palettes['black']!,
    ).wallpaper!.base;
    expect(Oklch.of(base).chroma, lessThan(0.01));
  });

  test('a color comes back from OKLCH as it was', () {
    for (final color in const [
      Color(0xFF5B1A8C),
      Color(0xFFD7FF3A),
      Color(0xFF000000),
      _white,
    ]) {
      expect(Oklch.of(color).toColor(), color);
    }
  });

  group('copyWith', () {
    final theme = TinodeChatTheme.fromPalette(TinodeChatPalette.neutral);

    test('with nothing keeps the new values too', () {
      final copy = theme.copyWith();
      for (final (name, read) in _fields) {
        expect(read(copy), read(theme), reason: name);
      }
    });

    test('a flat wallpaper color takes the place of the drawn one', () {
      final flat = theme.copyWith(wallpaperColor: Colors.white);
      expect(flat.wallpaperColor, Colors.white);
      expect(flat.wallpaper, isNull);
    });

    test('a color takes the place of its variants on bubbles', () {
      final copy = theme.copyWith(
        missedCallColor: Colors.orange,
        actionColor: Colors.teal,
      );
      expect(copy.ownFailedColor, isNull);
      expect(copy.peerFailedColor, isNull);
      expect(copy.peerAccentColor, isNull);
    });
  });

  test('lerp reaches each end, from a drawn wallpaper to a flat one too', () {
    final light = TinodeChatTheme.fromPalette(TinodeChatPalette.neutral);
    final dark = TinodeChatTheme.fromPalette(
      TinodeChatPalette.neutral,
      brightness: Brightness.dark,
    );
    final fallback = TinodeChatTheme.fallback(ThemeData());
    expect(fallback.wallpaper, isNull);

    for (final other in [dark, fallback]) {
      for (final (name, read) in _fields) {
        expect(read(light.lerp(other, 0)), read(light), reason: name);
        expect(read(light.lerp(other, 1)), read(other), reason: name);
      }
    }
  });
}

final List<(String, Object? Function(TinodeChatTheme))> _fields = [
  ('wallpaper', (t) => t.wallpaper),
  ('bubbleShadowColor', (t) => t.bubbleShadowColor),
  ('joinedBubbleRadius', (t) => t.joinedBubbleRadius),
  ('ownFailedColor', (t) => t.ownFailedColor),
  ('peerFailedColor', (t) => t.peerFailedColor),
  ('peerAccentColor', (t) => t.peerAccentColor),
];
