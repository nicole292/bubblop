import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../progress/medals.dart';
import 'type.dart';

/// A medal. Every kind has its own shape, colours and picture (a flame
/// shield for Hot streak, a star for Perfectionist, a hexagon mountain for
/// Climber…), framed in its tier's metal: bronze, silver, gold, or a
/// shimmering diamond rim with sparkles. Until it's won it is a pale
/// mystery shape with a lock.
class MedalBadge extends StatelessWidget {
  const MedalBadge({super.key, required this.kind, required this.tier, this.size = 64, this.ribbon = true});
  final MedalKind kind;
  final MedalTier tier;
  final double size;
  final bool ribbon;

  @override
  Widget build(BuildContext context) {
    final h = size * (ribbon ? 1.18 : 1);
    return SizedBox(
      width: size,
      height: h,
      child: CustomPaint(size: Size(size, h), painter: MedalPainter(kind, tier, ribbon: ribbon)),
    );
  }
}

/// The look of each kind: its outline, the colours of its little scene,
/// and its rim colours.
enum _Shape { shield, star, hexagon, bubble, octagon, winged, rounded, wreath, diamond, burst, flower }

({_Shape shape, List<Color> field}) _style(MedalKind k) => switch (k) {
      MedalKind.streak => (shape: _Shape.shield, field: const [Color(0xFFFF7A3D), Color(0xFFE8344E), Color(0xFF8E1036)]),
      MedalKind.perfect => (shape: _Shape.star, field: const [Color(0xFF8E6BFF), Color(0xFF4B2FC0), Color(0xFF241466)]),
      MedalKind.climber => (shape: _Shape.hexagon, field: const [Color(0xFFBDEBFF), Color(0xFF7FD3FF), Color(0xFF4AAEF0)]),
      MedalKind.popper => (shape: _Shape.bubble, field: const [Color(0xFF6FE3F5), Color(0xFF2EA6E8), Color(0xFF1856B8)]),
      MedalKind.chains => (shape: _Shape.octagon, field: const [Color(0xFFFF9EC8), Color(0xFFFF4D9A), Color(0xFFB0186A)]),
      MedalKind.scorer => (shape: _Shape.winged, field: const [Color(0xFF4B3FD0), Color(0xFF241A80), Color(0xFF0F0B3D)]),
      MedalKind.daily => (shape: _Shape.rounded, field: const [Color(0xFFA8F0A0), Color(0xFF3CC77E), Color(0xFF1A8A55)]),
      MedalKind.champion => (shape: _Shape.wreath, field: const [Color(0xFF6F8BFF), Color(0xFF3346D1), Color(0xFF1A2380)]),
      MedalKind.clean => (shape: _Shape.diamond, field: const [Color(0xFF9AF7EA), Color(0xFF2CC7C7), Color(0xFF0E7F98)]),
      MedalKind.fever => (shape: _Shape.burst, field: const [Color(0xFFFFC94D), Color(0xFFFF6A3D), Color(0xFFE81E63)]),
      MedalKind.collector => (shape: _Shape.flower, field: const [Color(0xFFC9A8FF), Color(0xFF8E5BF0), Color(0xFF4E25A8)]),
    };

/// Paints one medal: its own outline in the tier's metal, a little scene
/// inside with a full-colour picture, and trims that grow with the tier
/// (silver studs, a gold crest, a glowing diamond). A medal not yet won is
/// a pale silhouette with a lock.
class MedalPainter extends CustomPainter {
  MedalPainter(this.kind, this.tier, {this.ribbon = true});
  final MedalKind kind;
  final MedalTier tier;
  final bool ribbon;

  static const _ribbons = {
    MedalTier.bronze: [Color(0xFF3FA9F5), Color(0xFF1E78C8)],
    MedalTier.silver: [Color(0xFF2EC9A0), Color(0xFF1FA383)],
    MedalTier.gold: [Color(0xFFFF5C8A), Color(0xFFD9406E)],
    MedalTier.diamond: [Color(0xFF9B7BFF), Color(0xFF6A4BE0)],
  };

  static List<Color> _metal(MedalTier t) => switch (t) {
        MedalTier.bronze => const [Color(0xFFFFC79A), Color(0xFFD08048), Color(0xFF8E4E22)],
        MedalTier.silver => const [Color(0xFFFFFFFF), Color(0xFFC9D2E0), Color(0xFF7D8AA3)],
        MedalTier.gold => const [Color(0xFFFFF6B8), Color(0xFFFFC21A), Color(0xFFB87800)],
        MedalTier.diamond => const [Color(0xFFBFF6FF), Color(0xFFB59CFF), Color(0xFFFF9EE0), Color(0xFFFFE27A), Color(0xFF6FE3FF)],
        MedalTier.none => const [Color(0xFFF4F5FA), Color(0xFFDDE1EC), Color(0xFFC9CEDD)],
      };

  static const _lockedField = [Color(0xFFE9EBF3), Color(0xFFDADEEA), Color(0xFFCDD2E0)];
  static const _lockedInk = Color(0xFFC2C8D8);

  /// The medal's outline, about [r] around [c].
  static Path _shapePath(_Shape shape, Offset c, double r) {
    Path poly(int n, double turn, {double inner = 1, int teeth = 1}) {
      final p = Path();
      final count = n * teeth;
      for (var i = 0; i < count; i++) {
        final a = turn + i * math.pi * 2 / count;
        final d = teeth > 1 && i.isOdd ? r * inner : r;
        final q = c + Offset(math.cos(a), math.sin(a)) * d;
        i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
      }
      return p..close();
    }

    Path bumps(int n, double bumpR, double ring) {
      var p = Path()..addOval(Rect.fromCircle(center: c, radius: ring));
      for (var i = 0; i < n; i++) {
        final a = -math.pi / 2 + i * math.pi * 2 / n;
        p = Path.combine(PathOperation.union, p,
            Path()..addOval(Rect.fromCircle(center: c + Offset(math.cos(a), math.sin(a)) * (r - bumpR), radius: bumpR)));
      }
      return p;
    }

    switch (shape) {
      case _Shape.shield:
        return Path()
          ..moveTo(c.dx, c.dy - r)
          ..quadraticBezierTo(c.dx + r * 0.55, c.dy - r * 0.72, c.dx + r * 0.92, c.dy - r * 0.78)
          ..quadraticBezierTo(c.dx + r * 0.98, c.dy + r * 0.35, c.dx, c.dy + r)
          ..quadraticBezierTo(c.dx - r * 0.98, c.dy + r * 0.35, c.dx - r * 0.92, c.dy - r * 0.78)
          ..quadraticBezierTo(c.dx - r * 0.55, c.dy - r * 0.72, c.dx, c.dy - r)
          ..close();
      case _Shape.star:
        return poly(5, -math.pi / 2, inner: 0.64, teeth: 2);
      case _Shape.hexagon:
        return poly(6, -math.pi / 2);
      case _Shape.bubble:
        return bumps(10, r * 0.2, r * 0.86);
      case _Shape.octagon:
        return poly(8, -math.pi / 8);
      case _Shape.winged || _Shape.wreath:
        return Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.9));
      case _Shape.rounded:
        return Path()..addRRect(RRect.fromRectAndRadius(Rect.fromCircle(center: c, radius: r * 0.86), Radius.circular(r * 0.32)));
      case _Shape.diamond:
        return Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r * 0.92, c.dy)
          ..lineTo(c.dx, c.dy + r)
          ..lineTo(c.dx - r * 0.92, c.dy)
          ..close();
      case _Shape.burst:
        return poly(12, -math.pi / 2, inner: 0.8, teeth: 2);
      case _Shape.flower:
        return bumps(6, r * 0.36, r * 0.7);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, size.height - s / 2);
    final r = s * 0.44;
    final locked = tier == MedalTier.none;
    final style = _style(kind);
    final framed = style.shape == _Shape.winged || style.shape == _Shape.wreath;
    final outerR = framed ? r * 0.92 : r;

    if (ribbon) {
      final cols = _ribbons[tier] ?? const [Color(0xFFDDE1EE), Color(0xFFC9CEDF)];
      for (final side in [-1.0, 1.0]) {
        final path = Path()
          ..moveTo(s / 2 + side * s * 0.06, c.dy - r * 0.6)
          ..lineTo(s / 2 + side * s * 0.36, 0)
          ..lineTo(s / 2 + side * s * 0.12, 0)
          ..lineTo(s / 2 - side * s * 0.14, c.dy - r * 0.6)
          ..close();
        canvas.drawPath(path, Paint()..color = side < 0 ? cols[0] : cols[1]);
        // A stripe down the ribbon.
        canvas.drawLine(Offset(s / 2 + side * s * 0.24, 0), Offset(s / 2 - side * s * 0.01, c.dy - r * 0.62),
            Paint()
              ..strokeWidth = s * 0.025
              ..color = Colors.white.withValues(alpha: locked ? 0.3 : 0.45));
      }
    }

    // A diamond medal glows.
    if (tier == MedalTier.diamond) {
      canvas.drawCircle(
          c,
          r * 1.25,
          Paint()
            ..shader = RadialGradient(colors: [const Color(0xFFE6DBFF).withValues(alpha: 0.9), const Color(0x00B59CFF)])
                .createShader(Rect.fromCircle(center: c, radius: r * 1.25)));
    }

    final metal = _metal(tier);
    final rect = Rect.fromCircle(center: c, radius: r);
    final metalPaint = Paint()
      ..shader = tier == MedalTier.diamond
          ? SweepGradient(colors: [...metal, metal.first]).createShader(rect)
          : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: metal).createShader(rect);

    if (!locked) _behind(canvas, c, r, style.shape);
    if (style.shape == _Shape.winged) _wings(canvas, c, r, metalPaint, locked);
    if (style.shape == _Shape.wreath) _wreath(canvas, c, r, locked);

    // The rim: metal with a bevel.
    final outer = _shapePath(style.shape, c, outerR);
    canvas.drawPath(outer.shift(Offset(0, s * 0.03)), Paint()..color = Colors.black.withValues(alpha: locked ? 0.08 : 0.22));
    canvas.drawPath(outer, metalPaint);
    final bevel = _shapePath(style.shape, c, outerR * 0.9);
    canvas.drawPath(
        bevel,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.05
          ..color = Colors.white.withValues(alpha: locked ? 0.5 : 0.55));

    // The scene inside.
    final inner = _shapePath(style.shape, c, outerR * 0.8);
    final field = locked ? _lockedField : style.field;
    canvas.drawPath(
        inner,
        Paint()
          ..shader = RadialGradient(center: const Alignment(-0.2, -0.45), radius: 1.0, colors: field).createShader(rect));
    canvas.save();
    canvas.clipPath(inner);
    if (!locked) _scene(canvas, c, r);
    canvas.restore();
    canvas.drawPath(
        inner,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.035
          ..color = Colors.black.withValues(alpha: locked ? 0.05 : 0.18));

    // The picture, with a soft shadow.
    final e = r * 0.48;
    canvas.save();
    canvas.translate(0, s * 0.025);
    _emblem(canvas, c, e, mono: Colors.black.withValues(alpha: locked ? 0.06 : 0.22));
    canvas.restore();
    _emblem(canvas, c, e, mono: locked ? _lockedInk : null);

    // Gloss over the top.
    canvas.save();
    canvas.clipPath(inner);
    canvas.drawOval(Rect.fromCenter(center: c + Offset(-r * 0.2, -r * 0.62), width: r * 1.5, height: r * 0.7),
        Paint()..color = Colors.white.withValues(alpha: (locked ? 0.3 : 0.2) * Palette.shine));
    canvas.restore();

    if (locked) {
      _lock(canvas, c + Offset(r * 0.62, r * 0.62), r);
    } else {
      _trims(canvas, c, outerR, style.shape);
    }
  }

  // --- Around the medal ----------------------------------------------------

  /// Bits that stick out behind some medals.
  void _behind(Canvas canvas, Offset c, double r, _Shape shape) {
    switch (kind) {
      case MedalKind.streak:
        // Flames licking up around the shield.
        for (final (side, k) in const [(-1.0, 1.0), (1.0, 0.85)]) {
          final base = c + Offset(side * r * 0.72, -r * 0.35);
          final p = Path()
            ..moveTo(base.dx - side * r * 0.2, base.dy + r * 0.3)
            ..quadraticBezierTo(base.dx + side * r * 0.45, base.dy - r * 0.1 * k, base.dx + side * r * 0.2, base.dy - r * 0.75 * k)
            ..quadraticBezierTo(base.dx + side * r * 0.05, base.dy - r * 0.3, base.dx - side * r * 0.12, base.dy - r * 0.45 * k)
            ..quadraticBezierTo(base.dx - side * r * 0.1, base.dy - r * 0.05, base.dx - side * r * 0.2, base.dy + r * 0.3)
            ..close();
          canvas.drawPath(p, Paint()..color = const Color(0xFFFF9A2E));
          canvas.drawPath(p.transform((Matrix4.identity()
                    ..translateByDouble(base.dx, base.dy, 0, 1)
                    ..scaleByDouble(0.6, 0.6, 1, 1)
                    ..translateByDouble(-base.dx, -base.dy + r * 0.12, 0, 1))
                  .storage),
              Paint()..color = const Color(0xFFFFE066));
        }
      case MedalKind.popper:
        for (final (dx, dy, k) in const [(-0.98, -0.62, 0.14), (1.0, -0.4, 0.1), (0.92, 0.72, 0.12), (-1.02, 0.3, 0.08)]) {
          final at = c + Offset(dx * r, dy * r);
          canvas.drawCircle(at, r * k, Paint()..color = const Color(0xAAE8F8FF));
          canvas.drawCircle(at, r * k, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.03
            ..color = const Color(0xFF6FC8F5));
          canvas.drawCircle(at + Offset(-r * k * 0.35, -r * k * 0.35), r * k * 0.3, Paint()..color = Colors.white);
        }
      case MedalKind.fever:
        for (var i = 0; i < 8; i++) {
          final a = -math.pi / 2 + i * math.pi / 4 + math.pi / 8;
          final at = c + Offset(math.cos(a), math.sin(a)) * r * 1.05;
          _sparkle(canvas, at, r * (i.isEven ? 0.12 : 0.08), Paint()..color = i.isEven ? const Color(0xFFFFD23F) : const Color(0xFFFF7AB0));
        }
      case MedalKind.perfect:
        for (final (dx, dy, k) in const [(-1.0, -0.15, 0.12), (1.0, -0.15, 0.12), (0.0, -1.12, 0.1)]) {
          _sparkle(canvas, c + Offset(dx * r, dy * r), r * k, Paint()..color = const Color(0xFFFFD23F));
        }
      case _:
        break;
    }
  }

  /// Trims that grow with the tier: silver studs, a gold crest, diamond gems
  /// and sparkles.
  void _trims(Canvas canvas, Offset c, double r, _Shape shape) {
    final t = tier.index; // bronze 1 … diamond 4
    if (t >= 2) {
      // Studs on the rim, left and right.
      for (final side in [-1.0, 1.0]) {
        final at = c + Offset(side * r * (shape == _Shape.diamond ? 0.48 : 0.88), shape == _Shape.diamond ? -r * 0.46 : 0);
        canvas.drawCircle(at, r * 0.09, Paint()..color = tier == MedalTier.diamond ? const Color(0xFF6FE3FF) : Colors.white);
        canvas.drawCircle(at, r * 0.09, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.025
          ..color = Colors.black.withValues(alpha: 0.2));
        canvas.drawCircle(at + Offset(-r * 0.03, -r * 0.03), r * 0.03, Paint()..color = Colors.white);
      }
    }
    if (t >= 3) {
      // A crest at the bottom: a little banner with stars.
      final at = c + Offset(0, r * (shape == _Shape.star ? 0.62 : 0.86));
      final banner = Path()
        ..moveTo(at.dx - r * 0.5, at.dy - r * 0.12)
        ..lineTo(at.dx + r * 0.5, at.dy - r * 0.12)
        ..lineTo(at.dx + r * 0.42, at.dy)
        ..lineTo(at.dx + r * 0.5, at.dy + r * 0.12)
        ..lineTo(at.dx - r * 0.5, at.dy + r * 0.12)
        ..lineTo(at.dx - r * 0.42, at.dy)
        ..close();
      canvas.drawPath(banner, Paint()..color = tier == MedalTier.diamond ? const Color(0xFF7B5CFF) : const Color(0xFFE8344E));
      canvas.drawPath(banner, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.03
        ..color = const Color(0xFFFFE27A));
      for (var i = -1; i <= 1; i++) {
        canvas.drawPath(_star(at + Offset(i * r * 0.2, 0), r * (i == 0 ? 0.1 : 0.07)), Paint()..color = const Color(0xFFFFE27A));
      }
    }
    if (tier == MedalTier.diamond) {
      final sparkle = Paint()..color = Colors.white;
      for (final (dx, dy, k) in const [(-0.92, -0.78, 0.2), (0.95, -0.55, 0.15), (0.82, 0.8, 0.13), (-0.9, 0.62, 0.1)]) {
        _sparkle(canvas, c + Offset(dx * r, dy * r), r * k, sparkle);
      }
    }
  }

  static void _lock(Canvas canvas, Offset at, double r) {
    canvas.drawCircle(at, r * 0.3, Paint()..color = const Color(0xFF9AA1C4));
    canvas.drawCircle(at, r * 0.3, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.06
      ..color = Colors.white);
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: at + Offset(0, r * 0.05), width: r * 0.26, height: r * 0.2), Radius.circular(r * 0.04)),
        Paint()..color = Colors.white);
    canvas.drawArc(Rect.fromCenter(center: at - Offset(0, r * 0.06), width: r * 0.17, height: r * 0.2), math.pi, math.pi, false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.05
          ..color = Colors.white);
  }

  static void _sparkle(Canvas canvas, Offset at, double s, Paint paint) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4;
      final d = i.isEven ? s : s * 0.28;
      final p = at + Offset(math.cos(a) * d, math.sin(a) * d);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  static void _wings(Canvas canvas, Offset c, double r, Paint metal, bool locked) {
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.03
      ..color = Colors.black.withValues(alpha: locked ? 0.06 : 0.15);
    for (final side in [-1.0, 1.0]) {
      for (var i = 2; i >= 0; i--) {
        canvas.save();
        canvas.translate(c.dx + side * r * (0.66 + i * 0.09), c.dy - r * (0.05 - i * 0.12));
        canvas.rotate(side * (1.1 + i * 0.3));
        final feather = Rect.fromCenter(center: Offset(0, -r * 0.3), width: r * 0.28, height: r * (0.66 - i * 0.13));
        canvas.drawOval(feather, metal);
        canvas.drawOval(feather, edge);
        canvas.restore();
      }
    }
  }

  void _wreath(Canvas canvas, Offset c, double r, bool locked) {
    final leaf = locked
        ? const Color(0xFFD5D9E6)
        : (tier.index >= 3 ? const Color(0xFFFFC21A) : const Color(0xFF3FBF6F));
    final dark = locked ? const Color(0xFFC4C9D8) : Color.lerp(leaf, Colors.black, 0.25)!;
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 6; i++) {
        final a = math.pi / 2 + side * (0.35 + i * 0.4);
        final at = c + Offset(math.cos(a), math.sin(a)) * r * 1.0;
        canvas.save();
        canvas.translate(at.dx, at.dy);
        canvas.rotate(a + side * 0.9);
        final rect = Rect.fromCenter(center: Offset.zero, width: r * 0.38, height: r * 0.18);
        canvas.drawOval(rect, Paint()..color = i.isEven ? leaf : dark);
        canvas.restore();
      }
    }
    if (!locked) {
      // Berries.
      for (final side in [-1.0, 1.0]) {
        canvas.drawCircle(c + Offset(side * r * 0.98, r * 0.42), r * 0.07, Paint()..color = const Color(0xFFE8344E));
      }
    }
  }

  // --- Inside --------------------------------------------------------------

  /// A little scene behind the picture: rays, stars, embers, bubbles…
  void _scene(Canvas canvas, Offset c, double r) {
    Paint p(Color col) => Paint()..color = col;
    void rays(Color col, int n) {
      for (var i = 0; i < n; i++) {
        final a = i * math.pi * 2 / n;
        canvas.drawPath(
            Path()
              ..moveTo(c.dx, c.dy)
              ..lineTo(c.dx + math.cos(a - 0.13) * r * 1.4, c.dy + math.sin(a - 0.13) * r * 1.4)
              ..lineTo(c.dx + math.cos(a + 0.13) * r * 1.4, c.dy + math.sin(a + 0.13) * r * 1.4)
              ..close(),
            p(col));
      }
    }

    switch (kind) {
      case MedalKind.streak:
        for (final (dx, dy, k) in const [(-0.5, 0.5, 0.05), (0.45, 0.3, 0.04), (-0.35, -0.4, 0.035), (0.55, -0.35, 0.05), (0.1, 0.65, 0.035)]) {
          canvas.drawCircle(c + Offset(dx * r, dy * r), r * k, p(const Color(0xFFFFD23F)));
        }
      case MedalKind.perfect || MedalKind.scorer:
        final rnd = math.Random(kind.index);
        for (var i = 0; i < 14; i++) {
          final at = c + Offset((rnd.nextDouble() * 2 - 1) * r * 0.8, (rnd.nextDouble() * 2 - 1) * r * 0.8);
          _sparkle(canvas, at, r * (0.03 + rnd.nextDouble() * 0.05), p(Colors.white.withValues(alpha: 0.85)));
        }
        if (kind == MedalKind.scorer) {
          // A ringed planet in the corner.
          final at = c + Offset(-r * 0.45, r * 0.42);
          canvas.drawCircle(at, r * 0.16, p(const Color(0xFFFF8FB8)));
          canvas.drawOval(Rect.fromCenter(center: at, width: r * 0.5, height: r * 0.12),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = r * 0.035
                ..color = const Color(0xFFFFD23F));
        }
      case MedalKind.climber:
        canvas.drawCircle(c + Offset(r * 0.45, -r * 0.42), r * 0.2, p(const Color(0xFFFFE066)));
        canvas.drawOval(Rect.fromCenter(center: c + Offset(-r * 0.4, -r * 0.45), width: r * 0.42, height: r * 0.14), p(Colors.white.withValues(alpha: 0.9)));
        canvas.drawOval(Rect.fromCenter(center: c + Offset(-r * 0.3, -r * 0.52), width: r * 0.22, height: r * 0.14), p(Colors.white.withValues(alpha: 0.9)));
      case MedalKind.popper:
        for (var i = 0; i < 3; i++) {
          canvas.drawPath(
              Path()
                ..moveTo(c.dx - r * 0.7 + i * r * 0.45, c.dy - r)
                ..lineTo(c.dx - r * 0.5 + i * r * 0.45, c.dy - r)
                ..lineTo(c.dx - r * 0.1 + i * r * 0.45, c.dy + r)
                ..lineTo(c.dx - r * 0.4 + i * r * 0.45, c.dy + r)
                ..close(),
              p(Colors.white.withValues(alpha: 0.12)));
        }
      case MedalKind.chains || MedalKind.fever:
        rays(Colors.white.withValues(alpha: 0.16), 12);
      case MedalKind.champion:
        rays(Colors.white.withValues(alpha: 0.12), 16);
      case MedalKind.daily:
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(c + Offset(-r + i * r * 0.5, r * 0.75), r * 0.22, p(Colors.white.withValues(alpha: 0.18)));
        }
      case MedalKind.clean:
        for (var i = -2; i <= 2; i++) {
          canvas.drawLine(c + Offset(i * r * 0.35 - r * 0.5, r), c + Offset(i * r * 0.35 + r * 0.5, -r),
              Paint()
                ..strokeWidth = r * 0.1
                ..color = Colors.white.withValues(alpha: 0.12));
        }
      case MedalKind.collector:
        final rnd = math.Random(4);
        for (var i = 0; i < 8; i++) {
          canvas.drawCircle(c + Offset((rnd.nextDouble() * 2 - 1) * r * 0.8, (rnd.nextDouble() * 2 - 1) * r * 0.8), r * 0.04,
              p(const Color(0xFFFFE27A).withValues(alpha: 0.7)));
        }
    }
  }

  /// The kind's picture, about [e] around [c], in full colour (or all in
  /// [mono], for its shadow or a locked medal).
  void _emblem(Canvas canvas, Offset c, double e, {Color? mono}) {
    Paint p(Color col) => Paint()..color = mono ?? col;
    Paint g(List<Color> cols, Rect rect, {Alignment begin = Alignment.topCenter, Alignment end = Alignment.bottomCenter}) =>
        mono != null ? (Paint()..color = mono) : (Paint()..shader = LinearGradient(begin: begin, end: end, colors: cols).createShader(rect));
    Paint line(Color col, double w) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w
      ..color = mono ?? col;
    final box = Rect.fromCircle(center: c, radius: e);
    final shine = mono == null;

    switch (kind) {
      case MedalKind.streak:
        Path flame(double k, double dy) => Path()
          ..moveTo(c.dx, c.dy + e * 0.95 * k + dy)
          ..cubicTo(c.dx - e * 0.95 * k, c.dy + e * 0.85 * k + dy, c.dx - e * 0.85 * k, c.dy - e * 0.1 * k + dy, c.dx - e * 0.25 * k, c.dy - e * 0.55 * k + dy)
          ..cubicTo(c.dx - e * 0.25 * k, c.dy - e * 0.2 * k + dy, c.dx - e * 0.05 * k, c.dy - e * 0.05 * k + dy, c.dx + e * 0.05 * k, c.dy - e * 0.2 * k + dy)
          ..cubicTo(c.dx + e * 0.05 * k, c.dy - e * 0.55 * k + dy, c.dx + e * 0.1 * k, c.dy - e * 0.8 * k + dy, c.dx + e * 0.05 * k, c.dy - e * 1.0 * k + dy)
          ..cubicTo(c.dx + e * 0.75 * k, c.dy - e * 0.55 * k + dy, c.dx + e * 0.95 * k, c.dy + e * 0.5 * k + dy, c.dx, c.dy + e * 0.95 * k + dy)
          ..close();
        canvas.drawPath(flame(1.05, 0), p(const Color(0xFFFFE27A)));
        canvas.drawPath(flame(0.92, e * 0.04), g(const [Color(0xFFFFB020), Color(0xFFFF5A1F)], box));
        if (shine) {
          canvas.drawPath(flame(0.55, e * 0.38), p(const Color(0xFFFFE066)));
          canvas.drawPath(flame(0.28, e * 0.62), p(Colors.white));
        }
      case MedalKind.perfect:
        canvas.drawPath(_star(c + Offset(-e * 0.78, e * 0.5), e * 0.32), p(const Color(0xFFFF8FC8)));
        canvas.drawPath(_star(c + Offset(e * 0.78, e * 0.5), e * 0.32), p(const Color(0xFF7FF0D8)));
        final big = _star(c + Offset(0, -e * 0.08), e * 0.74);
        canvas.drawPath(big, g(const [Color(0xFFFFF6B8), Color(0xFFFFC21A), Color(0xFFFF9A1A)], box));
        canvas.drawPath(big, line(const Color(0xFFE08A00), e * 0.06));
        if (shine) {
          // Facets.
          for (var i = 0; i < 5; i++) {
            final a = -math.pi / 2 + i * math.pi * 2 / 5;
            canvas.drawLine(c + Offset(0, -e * 0.08), c + Offset(math.cos(a) * e * 0.7, math.sin(a) * e * 0.7 - e * 0.08),
                line(Colors.white.withValues(alpha: 0.5), e * 0.04));
          }
        }
      case MedalKind.climber:
        final back = Path()
          ..moveTo(c.dx - e * 0.2, c.dy + e * 0.75)
          ..lineTo(c.dx + e * 0.45, c.dy - e * 0.25)
          ..lineTo(c.dx + e * 1.05, c.dy + e * 0.75)
          ..close();
        canvas.drawPath(back, p(const Color(0xFF6A7BE0)));
        final front = Path()
          ..moveTo(c.dx - e * 1.05, c.dy + e * 0.75)
          ..lineTo(c.dx - e * 0.2, c.dy - e * 0.55)
          ..lineTo(c.dx + e * 0.6, c.dy + e * 0.75)
          ..close();
        canvas.drawPath(front, g(const [Color(0xFF5162D0), Color(0xFF2E3A9E)], box));
        final snow = Path()
          ..moveTo(c.dx - e * 0.2, c.dy - e * 0.55)
          ..lineTo(c.dx - e * 0.46, c.dy - e * 0.15)
          ..lineTo(c.dx - e * 0.3, c.dy - e * 0.22)
          ..lineTo(c.dx - e * 0.18, c.dy - e * 0.1)
          ..lineTo(c.dx - e * 0.04, c.dy - e * 0.22)
          ..lineTo(c.dx + e * 0.06, c.dy - e * 0.15)
          ..close();
        canvas.drawPath(snow, p(Colors.white));
        canvas.drawOval(Rect.fromCenter(center: c + Offset(0, e * 0.82), width: e * 2.3, height: e * 0.4), p(const Color(0xFF3CC77E)));
        canvas.drawLine(c + Offset(-e * 0.2, -e * 0.55), c + Offset(-e * 0.2, -e * 1.1), line(const Color(0xFF5A4636), e * 0.08));
        canvas.drawPath(
            Path()
              ..moveTo(c.dx - e * 0.17, c.dy - e * 1.12)
              ..lineTo(c.dx + e * 0.38, c.dy - e * 0.96)
              ..lineTo(c.dx - e * 0.17, c.dy - e * 0.78)
              ..close(),
            p(const Color(0xFFFF3B5C)));
      case MedalKind.popper:
        // Three glossy game balls.
        for (final (dx, dy, k, col) in const [
          (-0.38, 0.28, 0.5, Color(0xFFFF4D6D)),
          (0.45, 0.4, 0.42, Color(0xFFFFC21A)),
          (0.1, -0.45, 0.46, Color(0xFF3CC77E)),
        ]) {
          final at = c + Offset(dx * e, dy * e);
          final ball = Rect.fromCircle(center: at, radius: e * k);
          canvas.drawCircle(at, e * k,
              mono != null ? p(col) : (Paint()..shader = RadialGradient(center: const Alignment(-0.35, -0.4), colors: [Color.lerp(col, Colors.white, 0.45)!, col, Color.lerp(col, Colors.black, 0.25)!]).createShader(ball)));
          if (shine) canvas.drawCircle(at + Offset(-e * k * 0.38, -e * k * 0.38), e * k * 0.24, p(Colors.white.withValues(alpha: 0.9)));
        }
      case MedalKind.chains:
        final colors = [const Color(0xFFFFD23F), Colors.white, const Color(0xFF7FF0D8)];
        canvas.save();
        canvas.translate(c.dx, c.dy - e * 0.1);
        canvas.rotate(-math.pi / 5);
        for (var i = 0; i < 3; i++) {
          final link = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset((i - 1) * e * 0.62, 0), width: e * 0.82, height: e * 0.5), Radius.circular(e * 0.25));
          canvas.drawRRect(link, line(Color.lerp(colors[i], Colors.black, 0.3)!, e * 0.26));
          canvas.drawRRect(link, line(colors[i], e * 0.17));
        }
        canvas.restore();
        // "×3"
        final at = c + Offset(e * 0.55, e * 0.7);
        canvas.drawCircle(at, e * 0.36, p(const Color(0xFF7B5CFF)));
        if (shine) {
          canvas.drawCircle(at, e * 0.36, line(Colors.white, e * 0.06));
          final tp = TextPainter(
            text: TextSpan(text: '×3', style: TextStyle(fontSize: e * 0.42, fontWeight: FontWeight.w900, color: Colors.white, height: 1)),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
        }
      case MedalKind.scorer:
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(math.pi / 4);
        // The flame trail.
        final trail = Path()
          ..moveTo(-e * 0.24, e * 0.42)
          ..quadraticBezierTo(0, e * 1.35, e * 0.24, e * 0.42)
          ..close();
        canvas.drawPath(trail, p(const Color(0xFFFF8A1A)));
        if (shine) {
          canvas.drawPath(
              Path()
                ..moveTo(-e * 0.13, e * 0.42)
                ..quadraticBezierTo(0, e * 0.95, e * 0.13, e * 0.42)
                ..close(),
              p(const Color(0xFFFFE066)));
        }
        for (final side in [-1.0, 1.0]) {
          canvas.drawPath(
              Path()
                ..moveTo(side * e * 0.3, -e * 0.05)
                ..lineTo(side * e * 0.66, e * 0.52)
                ..lineTo(side * e * 0.26, e * 0.42)
                ..close(),
              p(const Color(0xFFFF3B5C)));
        }
        final body = Path()
          ..moveTo(0, -e * 1.05)
          ..quadraticBezierTo(e * 0.48, -e * 0.5, e * 0.33, e * 0.45)
          ..lineTo(-e * 0.33, e * 0.45)
          ..quadraticBezierTo(-e * 0.48, -e * 0.5, 0, -e * 1.05)
          ..close();
        canvas.drawPath(body, g(const [Colors.white, Color(0xFFD5DCF0)], box, begin: Alignment.centerLeft, end: Alignment.centerRight));
        if (shine) {
          canvas.save();
          canvas.clipPath(body);
          canvas.drawRect(Rect.fromLTWH(-e, -e * 1.1, e * 2, e * 0.42), p(const Color(0xFFFF3B5C)));
          canvas.restore();
        }
        canvas.drawCircle(Offset(0, -e * 0.22), e * 0.18, p(const Color(0xFF3FA9F5)));
        if (shine) {
          canvas.drawCircle(Offset(0, -e * 0.22), e * 0.18, line(const Color(0xFF8592A8), e * 0.06));
          canvas.drawCircle(Offset(-e * 0.05, -e * 0.27), e * 0.05, p(Colors.white));
        }
        canvas.restore();
      case MedalKind.daily:
        final card = RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, e * 0.12), width: e * 1.65, height: e * 1.5), Radius.circular(e * 0.24));
        canvas.drawRRect(card, p(Colors.white));
        if (shine) {
          canvas.save();
          canvas.clipRRect(card);
          canvas.drawRect(Rect.fromLTWH(card.left, card.top, card.width, e * 0.42), p(const Color(0xFFFF4D6D)));
          canvas.restore();
          // The days, some ticked.
          for (var i = 0; i < 6; i++) {
            final at = Offset(card.left + e * 0.32 + (i % 3) * e * 0.5, card.top + e * 0.7 + (i ~/ 3) * e * 0.42);
            if (i == 4) {
              canvas.drawPath(_heart(at + Offset(0, e * 0.02), e * 0.2), p(const Color(0xFFFF4D7E)));
            } else {
              canvas.drawCircle(at, e * 0.1, p(i < 4 ? const Color(0xFF3CC77E) : const Color(0xFFDDE1EC)));
            }
          }
        }
        for (final side in [-1.0, 1.0]) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(side * e * 0.45, -e * 0.62), width: e * 0.18, height: e * 0.44), Radius.circular(e * 0.09)),
              p(const Color(0xFF5A6380)));
        }
      case MedalKind.champion:
        final cup = Path()
          ..moveTo(c.dx - e * 0.66, c.dy - e * 0.9)
          ..lineTo(c.dx + e * 0.66, c.dy - e * 0.9)
          ..quadraticBezierTo(c.dx + e * 0.66, c.dy + e * 0.15, c.dx, c.dy + e * 0.25)
          ..quadraticBezierTo(c.dx - e * 0.66, c.dy + e * 0.15, c.dx - e * 0.66, c.dy - e * 0.9)
          ..close();
        final gold = g(const [Color(0xFFFFF3A8), Color(0xFFFFC21A), Color(0xFFE08A00)], box, begin: Alignment.centerLeft, end: Alignment.centerRight);
        for (final side in [-1.0, 1.0]) {
          canvas.drawArc(Rect.fromCenter(center: c + Offset(side * e * 0.66, -e * 0.48), width: e * 0.58, height: e * 0.58),
              side < 0 ? math.pi * 0.5 : -math.pi * 0.5, math.pi, false, line(const Color(0xFFFFC21A), e * 0.14));
        }
        canvas.drawPath(cup, gold);
        canvas.drawRect(Rect.fromCenter(center: c + Offset(0, e * 0.45), width: e * 0.22, height: e * 0.42), gold);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, e * 0.78), width: e * 0.95, height: e * 0.28), Radius.circular(e * 0.08)),
            p(const Color(0xFF8E4E22)));
        if (shine) {
          canvas.drawPath(_star(c + Offset(0, -e * 0.4), e * 0.26), p(Colors.white));
          canvas.drawLine(c + Offset(-e * 0.45, -e * 0.78), c + Offset(-e * 0.4, -e * 0.2), line(Colors.white.withValues(alpha: 0.6), e * 0.08));
        }
      case MedalKind.clean:
        final heart = _heart(c + Offset(0, e * 0.05), e * 0.9);
        canvas.drawPath(heart, g(const [Color(0xFFFF8FB0), Color(0xFFFF3B6E)], box));
        if (shine) {
          canvas.drawPath(
              Path()
                ..moveTo(c.dx - e * 0.38, c.dy - e * 0.05)
                ..lineTo(c.dx - e * 0.08, c.dy + e * 0.25)
                ..lineTo(c.dx + e * 0.42, c.dy - e * 0.32),
              line(Colors.white, e * 0.2));
          canvas.drawOval(Rect.fromCenter(center: c + Offset(-e * 0.45, -e * 0.42), width: e * 0.32, height: e * 0.18), p(Colors.white.withValues(alpha: 0.6)));
          // A halo: no help needed.
          canvas.drawOval(Rect.fromCenter(center: c + Offset(0, -e * 0.95), width: e * 0.95, height: e * 0.26), line(const Color(0xFFFFE066), e * 0.1));
        }
      case MedalKind.fever:
        final bolt = Path()
          ..moveTo(c.dx + e * 0.22, c.dy - e * 1.05)
          ..lineTo(c.dx - e * 0.6, c.dy + e * 0.15)
          ..lineTo(c.dx - e * 0.05, c.dy + e * 0.15)
          ..lineTo(c.dx - e * 0.28, c.dy + e * 1.05)
          ..lineTo(c.dx + e * 0.65, c.dy - e * 0.22)
          ..lineTo(c.dx + e * 0.1, c.dy - e * 0.22)
          ..close();
        canvas.drawPath(bolt, g(const [Color(0xFFFFFBD0), Color(0xFFFFE14D), Color(0xFFFFB020)], box));
        canvas.drawPath(bolt, line(const Color(0xFFFF7A1A), e * 0.07));
      case MedalKind.collector:
        // An open treasure chest, gems spilling out.
        final lidBack = Path()
          ..moveTo(c.dx - e * 0.85, c.dy - e * 0.05)
          ..lineTo(c.dx - e * 0.7, c.dy - e * 0.85)
          ..lineTo(c.dx + e * 0.7, c.dy - e * 0.85)
          ..lineTo(c.dx + e * 0.85, c.dy - e * 0.05)
          ..close();
        canvas.drawPath(lidBack, p(const Color(0xFF7A3E1E)));
        if (shine) {
          canvas.drawOval(Rect.fromCenter(center: c + Offset(0, -e * 0.1), width: e * 1.5, height: e * 0.5), p(const Color(0xFFFFE27A)));
          for (final (dx, dy, col) in const [(-0.45, -0.22, Color(0xFFFF4D6D)), (0.0, -0.32, Color(0xFF4CD6F0)), (0.42, -0.2, Color(0xFF3CC77E))]) {
            final at = c + Offset(dx * e, dy * e);
            final gem = Path()
              ..moveTo(at.dx, at.dy - e * 0.18)
              ..lineTo(at.dx + e * 0.14, at.dy)
              ..lineTo(at.dx, at.dy + e * 0.16)
              ..lineTo(at.dx - e * 0.14, at.dy)
              ..close();
            canvas.drawPath(gem, p(col));
            canvas.drawCircle(at + Offset(-e * 0.03, -e * 0.05), e * 0.03, p(Colors.white));
          }
        }
        final chest = RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, e * 0.42), width: e * 1.8, height: e * 0.95), Radius.circular(e * 0.14));
        canvas.drawRRect(chest, g(const [Color(0xFFC87A3E), Color(0xFF8E4E22)], box));
        for (final x in [-0.55, 0.55]) {
          canvas.drawRect(Rect.fromCenter(center: c + Offset(x * e, e * 0.42), width: e * 0.16, height: e * 0.95), p(const Color(0xFFFFC21A)));
        }
        canvas.drawRect(Rect.fromLTWH(chest.left, chest.top, chest.width, e * 0.14), p(const Color(0xFFFFC21A)));
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, e * 0.38), width: e * 0.32, height: e * 0.38), Radius.circular(e * 0.07)),
            p(const Color(0xFFFFE27A)));
    }
  }

  static Path _star(Offset at, double s) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final d = i.isEven ? s : s * 0.48;
      final q = at + Offset(math.cos(a) * d, math.sin(a) * d);
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    return p..close();
  }

  static Path _heart(Offset at, double s) {
    final p = Path()..moveTo(at.dx, at.dy + s * 0.9);
    p.cubicTo(at.dx - s * 1.3, at.dy, at.dx - s * 0.6, at.dy - s * 1.1, at.dx, at.dy - s * 0.35);
    p.cubicTo(at.dx + s * 0.6, at.dy - s * 1.1, at.dx + s * 1.3, at.dy, at.dx, at.dy + s * 0.9);
    return p..close();
  }

  @override
  bool shouldRepaint(MedalPainter old) => old.tier != tier || old.kind != kind || old.ribbon != ribbon;
}

/// A few small medals in a row (the best ones), for next to a name.
class MedalStrip extends StatelessWidget {
  const MedalStrip({super.key, required this.medals, this.size = 20});
  final List<(MedalKind, MedalTier)> medals;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (k, t) in medals)
            Padding(
              padding: EdgeInsets.only(right: size * 0.12),
              child: MedalBadge(kind: k, tier: t, size: size, ribbon: false),
            ),
        ],
      );
}

/// "New medal!" sliding down from the top when a medal goes up a tier.
class MedalToast extends StatefulWidget {
  const MedalToast({super.key, required this.medals});
  final ValueNotifier<MedalUp?> medals;

  @override
  State<MedalToast> createState() => _MedalToastState();
}

class _MedalToastState extends State<MedalToast> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));
  MedalUp? _showing;

  @override
  void initState() {
    super.initState();
    widget.medals.addListener(_changed);
  }

  @override
  void dispose() {
    widget.medals.removeListener(_changed);
    _anim.dispose();
    super.dispose();
  }

  void _changed() {
    final up = widget.medals.value;
    if (up == null) return;
    setState(() => _showing = up);
    _anim.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final up = _showing;
    if (up == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, child) {
          final t = _anim.value;
          // In over 0.12, stay, out over the last 0.15.
          final k = t < 0.12 ? Curves.easeOutBack.transform(t / 0.12) : (t > 0.85 ? 1 - (t - 0.85) / 0.15 : 1.0);
          if (t <= 0 || t >= 1) return const SizedBox.shrink();
          return Align(
            alignment: Alignment.topCenter,
            child: Transform.translate(offset: Offset(0, -120 * (1 - k)), child: Opacity(opacity: k.clamp(0.0, 1.0), child: child)),
          );
        },
        child: SafeArea(
          child: Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.fromLTRB(10, 8, 18, 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: up.tier.color, width: 3),
              boxShadow: const [BoxShadow(color: Color(0x553A2D9E), blurRadius: 18, offset: Offset(0, 6))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                MedalBadge(kind: up.kind, tier: up.tier, size: 46),
                const SizedBox(width: 10),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NEW ${up.tier.label.toUpperCase()} MEDAL!',
                        style: PopType.of(12, 1000, color: Color.lerp(up.tier.color, Colors.black, 0.3)!, spacing: 1)),
                    Text(up.kind.title, style: PopType.of(18, 1000)),
                    Text('+${up.tier.coins} coins', style: PopType.of(12, 900, color: const Color(0xFFB87800), numbers: true)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
