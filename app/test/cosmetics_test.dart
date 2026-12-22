import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/game/palette.dart';
import 'package:project_pop/progress/cosmetics.dart';
import 'package:project_pop/render/piece_shapes.dart';

/// CIELAB colour (perceived lightness and hue), for measuring how different
/// two colours look.
List<double> lab(Color c) {
  double lin(double v) => v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  final r = lin(c.r), g = lin(c.g), b = lin(c.b);
  final x = (r * 0.4124 + g * 0.3576 + b * 0.1805) / 0.95047;
  final y = r * 0.2126 + g * 0.7152 + b * 0.0722;
  final z = (r * 0.0193 + g * 0.1192 + b * 0.9505) / 1.08883;
  double f(double t) => t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
  return [116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))];
}

/// Perceived difference between two colours (ΔE 1976; ~2 is just visible).
double difference(Color a, Color b) {
  final p = lab(a), q = lab(b);
  return math.sqrt(math.pow(p[0] - q[0], 2) + math.pow(p[1] - q[1], 2) + math.pow(p[2] - q[2], 2));
}

void main() {
  final ballSets = Cosmetics.ofKind(CosmeticKind.balls);
  // Ball sets, and the colours each shape brings with it.
  final colourSets = [
    ...ballSets,
    for (final t in ShapeThemes.all) Cosmetic('theme.${t.name}', CosmeticKind.balls, t.name, t.balls, const FreeUnlock()),
  ];

  test('every ball set has five colours that are easy to tell apart', () {
    for (final set in colourSets) {
      expect(set.colors.length, 5, reason: set.name);
      for (var i = 0; i < 5; i++) {
        for (var j = i + 1; j < 5; j++) {
          expect(
            difference(set.colors[i], set.colors[j]),
            greaterThan(45),
            reason: '${set.name}: colours $i and $j look too alike',
          );
        }
      }
    }
  });

  test('the colours stay easy to tell apart at both ends of the Shiny to Light line', () {
    addTearDown(() => Palette.setLight(Palette.standardLight));
    for (final light in [0.0, 1.0]) {
      Palette.setLight(light);
      for (final set in colourSets) {
        final colors = [for (final c in set.colors) Palette.tone(c)];
        for (var i = 0; i < 5; i++) {
          for (var j = i + 1; j < 5; j++) {
            expect(difference(colors[i], colors[j]), greaterThan(28), reason: '${set.name} at $light: colours $i and $j look too alike');
          }
        }
      }
    }
  });

  test('every ball stands out on the light and the dark board', () {
    for (final set in colourSets) {
      for (final (i, color) in set.colors.indexed) {
        for (final well in [const Color(0xFFF1F4FF), const Color(0xFF1C1F3E)]) {
          expect(difference(color, well), greaterThan(35), reason: '${set.name}: colour $i fades into the board');
        }
      }
    }
  });

  test('ball sets look clearly different from each other', () {
    for (var a = 0; a < colourSets.length; a++) {
      for (var b = a + 1; b < colourSets.length; b++) {
        var total = 0.0;
        for (var i = 0; i < 5; i++) {
          total += difference(colourSets[a].colors[i], colourSets[b].colors[i]);
        }
        expect(total / 5, greaterThan(22), reason: '${colourSets[a].name} and ${colourSets[b].name} look alike');
      }
    }
  });

  test('skies have three colours and stay light behind white text', () {
    for (final sky in [
      ...Cosmetics.ofKind(CosmeticKind.sky),
      for (final t in ShapeThemes.all) Cosmetic('sky.${t.name}', CosmeticKind.sky, t.name, t.sky, const FreeUnlock()),
    ]) {
      expect(sky.colors.length, 3, reason: sky.name);
      for (final c in sky.colors) {
        expect(lab(c)[0], inInclusiveRange(50, 85), reason: '${sky.name}: too dark or too pale');
      }
    }
  });

  test('every shape fills its cell without touching a neighbour', () {
    const r = 100.0;
    // Balls are 0.47 of a cell, so half a cell is 1.064 radii.
    for (final set in Cosmetics.ofKind(CosmeticKind.shape)) {
      expect(set.colors, isEmpty, reason: '${set.name}: shapes keep the chosen colours');
      final path = piecePath(set.shape, r);
      if (set.shape == PieceShape.ball) {
        expect(path, isNull);
        continue;
      }
      if (set.shape.isArt) {
        // A Blender piece: its layers must be in the assets (the renders keep
        // within the same frame as a ball, tools/blender/make_pieces.py).
        expect(path, isNull, reason: set.name);
        for (final layer in ['body', 'gloss']) {
          expect(
            File('assets/pieces/${set.shape.name}_$layer.png').existsSync(),
            isTrue,
            reason: '${set.name}: $layer layer missing',
          );
        }
        expect(set.family, isNotNull, reason: '${set.name} needs a family in the Style screen');
        continue;
      }
      final bounds = path!.getBounds();
      expect(bounds.width, inInclusiveRange(r * 1.7, r * 2.12), reason: set.name);
      expect(bounds.height, inInclusiveRange(r * 1.7, r * 2.12), reason: set.name);
      for (final edge in [bounds.left, bounds.top, -bounds.right, -bounds.bottom]) {
        expect(edge, greaterThanOrEqualTo(-r * 1.064), reason: '${set.name} reaches into the next cell');
      }
      // The material is drawn out to shapeCover radii; the outline must stay inside it.
      for (final metric in path.computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += 2) {
          expect(
            metric.getTangentForOffset(d)!.position.distance,
            lessThanOrEqualTo(r * shapeCover),
            reason: '${set.name} pokes out of its shading',
          );
        }
      }
    }
  });

  test('every 3D piece has a cosmetic, and every ball set its own finish', () {
    final shapes = Cosmetics.ofKind(CosmeticKind.shape).map((c) => c.shape).toSet();
    for (final shape in PieceShape.values) {
      expect(shapes, contains(shape), reason: '$shape can never be chosen');
    }
    final finishes = ballSets.map((c) => c.finish).toSet();
    expect(finishes.length, ballSets.length);
  });

  test('ids are unique and every id can be looked up', () {
    final ids = Cosmetics.all.map((c) => c.id).toSet();
    expect(ids.length, Cosmetics.all.length);
    for (final c in Cosmetics.all) {
      expect(Cosmetics.byId(c.id), same(c));
    }
  });
}
