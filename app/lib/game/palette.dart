import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show HSVColor;

import '../progress/cosmetics.dart';

/// "Bright & Bouncy" colour tokens. Every screen uses these. The surfaces
/// and text switch with [dark]; the bright accents stay the same in both.
abstract final class Palette {
  /// Dark mode: night skies, deep indigo cards, light text. Set from the
  /// Light / Dark / Auto setting (see ThemeSwitch in ui/theme_switch.dart).
  static bool dark = false;

  // Sky behind everything: bright, airy, a little playful. Set by the
  // chosen sky cosmetic ([apply]). At night: a deep blue-to-violet sky with
  // a hint of the chosen sky's colours (stars are drawn by SkyBackground).
  static Color _skyTop = Cosmetics.day.colors[0];
  static Color _skyMid = Cosmetics.day.colors[1];
  static Color _skyBottom = Cosmetics.day.colors[2];
  static Color get skyTop => dark ? Color.lerp(const Color(0xFF0C1449), _skyTop, 0.18)! : _skyTop;
  static Color get skyMid => dark ? Color.lerp(const Color(0xFF231A63), _skyMid, 0.18)! : _skyMid;
  static Color get skyBottom => dark ? Color.lerp(const Color(0xFF431B6B), _skyBottom, 0.18)! : _skyBottom;

  // Board card.
  static Color get card => dark ? const Color(0xFF20265E) : const Color(0xFFFFFFFF);
  static Color get well => dark ? const Color(0xFF151A47) : const Color(0xFFF1F4FF);
  static Color get laneAlt => dark ? const Color(0xFF1B2152) : const Color(0xFFE8EDFF);
  static Color get cardShadow => dark ? const Color(0x99050320) : const Color(0x553A2D9E);
  static Color get panelShadow => dark ? const Color(0x80050320) : const Color(0x2E3A2D9E);
  static Color get socket => dark ? const Color(0xFF2B3270) : const Color(0xFFE4E9FF);

  /// A faint lit rim around cards at night, so they stand off the sky.
  /// Invisible by day.
  static Color get edge => dark ? const Color(0x38B9C3FF) : const Color(0x00FFFFFF);

  /// Dims the screen behind a pop-up card.
  static Color get scrim => dark ? const Color(0xFF05061A) : const Color(0xFF26285A);

  /// The warm cream behind an affordable price or a coin reward.
  static Color get cream => dark ? const Color(0xFF4A3B1C) : const Color(0xFFFFF4D6);

  // Text and UI.
  static Color get ink => dark ? const Color(0xFFF0F1FF) : const Color(0xFF26285A);
  static Color get inkSoft => dark ? const Color(0xFFAEB4E8) : const Color(0xFF7B80B0);
  static Color get pipEmpty => dark ? const Color(0xFF333B7A) : const Color(0xFFDDE2FA);
  static const accent = Color(0xFF7B5CFF);
  static const gold = Color(0xFFFFB020);
  static const danger = Color(0xFFFF4D5E);
  static const success = Color(0xFF22C55E);
  static const coin = Color(0xFFFFB020);
  static const buttonStart = Color(0xFFFFA62B);
  static const buttonEnd = Color(0xFFFF5C8A);
  static const buttonBase = Color(0xFFD9406E);

  /// The ball colours in colour-index order, from the chosen ball set
  /// ([apply]). Classic: cherry, sunflower, fresh green, sky blue, grape.
  /// Every set differs in brightness as well as hue, since colour is the
  /// only cue on a ball.
  static List<Color> balls = Cosmetics.classic.colors;

  /// The outline of every piece, from the chosen shape set ([apply]).
  static PieceShape shape = PieceShape.ball;

  /// The standard spot on the player's Deep to Light line ([setLight]).
  static const standardLight = 0.5;

  static double _light = standardLight;

  /// Where the player put the line, to notice when it changes.
  static double get light => _light;

  /// How strong every shiny highlight is.
  static const shine = 0.7;

  /// How dark the shaded side of a ball is: 1.2 deep, 0.4 standard, 0 light.
  static double get shade => _light <= standardLight
      ? lerpDouble(1.2, 0.4, _light / standardLight)!
      : lerpDouble(0.4, 0, (_light - standardLight) / (1 - standardLight))!;

  /// Sets how deep (0) or light (1) the balls are.
  static void setLight(double value) {
    _light = value.clamp(0.0, 1.0);
    balls = [for (final c in _baseBalls) tone(c)];
  }

  /// [color] as deep or light as the player likes: richer and darker below
  /// standard, paler above it. Not all the way, so the colours stay easy to
  /// tell apart.
  static Color tone(Color color) {
    final d = (_light - standardLight) / 0.5;
    if (d == 0) return color;
    if (d > 0) return Color.lerp(color, const Color(0xFFFFFFFF), d * 0.38)!;
    // Dark yellow is a muddy brown, so yellows turn to amber instead.
    final c = HSVColor.fromColor(color);
    final yellow = math.max(0.0, 1 - (c.hue - 50).abs() / 25);
    return c
        .withHue(c.hue + 16 * yellow * d)
        .withSaturation(math.min(1, c.saturation * (1 - 0.18 * d)))
        .withValue(c.value * (1 + (0.36 - 0.2 * yellow) * d))
        .toColor();
  }

  static List<Color> _baseBalls = Cosmetics.classic.colors;

  /// The surface of the chosen ball set ([apply]).
  static Finish finish = Finish.gloss;

  /// Switches to the player's chosen ball set, shape and sky.
  /// A shape other than the plain ball brings its own colours and sky
  /// ([PieceShape.theme]), so the whole game matches it.
  static void apply({required Cosmetic balls, required Cosmetic shape, required Cosmetic sky}) {
    final theme = shape.shape.theme;
    _baseBalls = theme?.balls ?? balls.colors;
    Palette.balls = [for (final c in _baseBalls) tone(c)];
    Palette.shape = shape.shape;
    Palette.finish = balls.finish;
    final skyColors = theme?.sky ?? sky.colors;
    _skyTop = skyColors[0];
    _skyMid = skyColors[1];
    _skyBottom = skyColors[2];
  }
}
