import 'dart:math' as math;
import 'dart:ui';

import 'effects.dart';

final _random = math.Random();

/// Party pieces for a win. Confetti every time; a 3-star win or a new best
/// gets fireworks too.
enum Celebration { confetti, hearts, stars, balloons, snow, fireworks, gems, rainbow }

/// Plays [party] over [area] (the board) when a level is won or a best is
/// beaten. Everything is built from [Effects] pieces, spread over about two
/// seconds with delays.
void celebrate(Effects fx, Rect area, Celebration party, List<Color> colors) {
  Color pick() => colors[_random.nextInt(colors.length)];
  double rnd(double a, double b) => a + _random.nextDouble() * (b - a);
  Offset topSpot() => Offset(rnd(area.left, area.right), area.top - fx.cell * 0.5);
  // A shower of [glyph] drifting down from above the board.
  void shower(BitGlyph glyph, Color Function() color, {int count = 34, double size = 0.22, double speed = 3.2}) {
    for (var i = 0; i < count; i++) {
      fx.float(
        topSpot(),
        color(),
        glyph,
        velocity: Offset(rnd(-0.6, 0.6), rnd(speed * 0.7, speed * 1.2)),
        size: rnd(size * 0.75, size * 1.3),
        life: rnd(2.2, 3.0),
        delay: rnd(0, 1.4),
        spin: rnd(-2, 2),
      );
    }
  }

  // Every celebration opens with a little confetti pop in the middle.
  void pop() {
    for (var i = 0; i < colors.length; i++) {
      fx.confetti(area.center.translate((i - colors.length / 2) * 40.0, -40), colors[i], count: 8, power: 2.5);
    }
  }

  switch (party) {
    case Celebration.confetti:
      for (var i = 0; i < colors.length; i++) {
        fx.confetti(area.center.translate((i - 2) * 40.0, -40), colors[i], count: 14, power: 2.5);
      }
    case Celebration.hearts:
      pop();
      const pinks = [Color(0xFFFF5C8A), Color(0xFFFF8FB1), Color(0xFFE8344E), Color(0xFFFFB3C8)];
      shower(BitGlyph.heart, () => pinks[_random.nextInt(pinks.length)]);
    case Celebration.stars:
      pop();
      const golds = [Color(0xFFFFD23F), Color(0xFFFFE27A), Color(0xFFFFB020), Color(0xFFFFFFFF)];
      shower(BitGlyph.star, () => golds[_random.nextInt(golds.length)], speed: 3.8);
      for (var i = 0; i < 14; i++) {
        fx.star(Offset(rnd(area.left, area.right), rnd(area.top, area.bottom)),
            size: rnd(0.2, 0.35), color: const Color(0xFFFFF3B8), delay: rnd(0, 1.6), life: 0.6);
      }
    case Celebration.balloons:
      // Balloons rise from below the board, swaying a little.
      for (var i = 0; i < 22; i++) {
        fx.float(
          Offset(rnd(area.left, area.right), area.bottom + fx.cell),
          pick(),
          BitGlyph.balloon,
          velocity: Offset(rnd(-0.4, 0.4), -rnd(2.6, 4.2)),
          fall: 0,
          size: rnd(0.32, 0.46),
          life: rnd(2.6, 3.4),
          delay: rnd(0, 1.2),
        );
      }
    case Celebration.snow:
      shower(BitGlyph.snowflake, () => _random.nextBool() ? const Color(0xFFFFFFFF) : const Color(0xFFCFE8FF),
          count: 50, size: 0.24, speed: 2.4);
      for (var i = 0; i < 3; i++) {
        fx.ring(area.center, const Color(0xFFCFE8FF), from: 0.5, to: 4, life: 0.7, width: 0.12, delay: i * 0.25);
      }
    case Celebration.fireworks:
      // Rockets burst one after another at different spots.
      for (var i = 0; i < 7; i++) {
        final at = Offset(rnd(area.left + area.width * 0.15, area.right - area.width * 0.15),
            rnd(area.top + area.height * 0.1, area.center.dy));
        final color = pick();
        final delay = i * 0.28;
        fx
          ..flash(at, color, from: 0.4, to: 1.4, life: 0.35, delay: delay)
          ..ring(at, color, from: 0.3, to: 2.4, life: 0.6, width: 0.1, delay: delay)
          ..confetti(at, color, count: 18, power: 3, delay: delay);
        for (var k = 0; k < 6; k++) {
          final a = k * math.pi / 3;
          fx.star(at + Offset(math.cos(a), math.sin(a)) * fx.cell * 1.4,
              size: 0.18, color: const Color(0xFFFFFFFF), delay: delay + 0.1, life: 0.45);
        }
      }
    case Celebration.gems:
      pop();
      const gems = [Color(0xFF4CD6F0), Color(0xFF9B59F6), Color(0xFF2ED573), Color(0xFFFF4757), Color(0xFFFFFFFF)];
      shower(BitGlyph.diamond, () => gems[_random.nextInt(gems.length)], size: 0.2, speed: 4);
      for (var i = 0; i < 16; i++) {
        fx.star(Offset(rnd(area.left, area.right), rnd(area.top, area.bottom)),
            size: rnd(0.15, 0.25), delay: rnd(0, 1.8), life: 0.5);
      }
    case Celebration.rainbow:
      // Rings in every colour, then a candy shower and balloons.
      const rainbow = [
        Color(0xFFFF4757),
        Color(0xFFFFA62B),
        Color(0xFFFFD23F),
        Color(0xFF2ED573),
        Color(0xFF1E90FF),
        Color(0xFF9B59F6),
      ];
      for (var i = 0; i < rainbow.length; i++) {
        fx.ring(area.center, rainbow[i], from: 0.4, to: 3.5 + i * 0.4, life: 0.8, width: 0.18, delay: i * 0.08);
      }
      pop();
      shower(BitGlyph.sprinkle, () => rainbow[_random.nextInt(rainbow.length)], count: 30, size: 0.2);
      for (var i = 0; i < 10; i++) {
        fx.float(
          Offset(rnd(area.left, area.right), area.bottom + fx.cell),
          rainbow[i % rainbow.length],
          BitGlyph.balloon,
          velocity: Offset(rnd(-0.3, 0.3), -rnd(2.8, 4)),
          size: rnd(0.32, 0.42),
          life: 3,
          delay: 0.4 + rnd(0, 1),
        );
      }
  }
}
