import 'dart:math' as math;

import 'package:flutter/material.dart';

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

/// The look of each kind: its shape and its colours.
enum _Shape { shield, star, hexagon, bubble, octagon, winged, rounded, wreath, diamond, burst, flower }

({_Shape shape, Color light, Color dark}) _style(MedalKind k) => switch (k) {
      MedalKind.streak => (shape: _Shape.shield, light: const Color(0xFFFF8A4C), dark: const Color(0xFFE8344E)),
      MedalKind.perfect => (shape: _Shape.star, light: const Color(0xFFB59CFF), dark: const Color(0xFF6A4BE0)),
      MedalKind.climber => (shape: _Shape.hexagon, light: const Color(0xFF5FE0CF), dark: const Color(0xFF14998A)),
      MedalKind.popper => (shape: _Shape.bubble, light: const Color(0xFF8FDBFF), dark: const Color(0xFF2E8FE0)),
      MedalKind.chains => (shape: _Shape.octagon, light: const Color(0xFFFF9EC4), dark: const Color(0xFFE0407A)),
      MedalKind.scorer => (shape: _Shape.winged, light: const Color(0xFFFFD45C), dark: const Color(0xFFFF8A1A)),
      MedalKind.daily => (shape: _Shape.rounded, light: const Color(0xFF9BEA8A), dark: const Color(0xFF26A865)),
      MedalKind.champion => (shape: _Shape.wreath, light: const Color(0xFF7F9BFF), dark: const Color(0xFF3346D1)),
      MedalKind.clean => (shape: _Shape.diamond, light: const Color(0xFF8AF0E6), dark: const Color(0xFF1AA8B8)),
      MedalKind.fever => (shape: _Shape.burst, light: const Color(0xFFFF7A9E), dark: const Color(0xFFC8183C)),
      MedalKind.collector => (shape: _Shape.flower, light: const Color(0xFFFFC27A), dark: const Color(0xFFC86A1E)),
    };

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
        MedalTier.bronze => const [Color(0xFFF2B27A), Color(0xFFC77A3E), Color(0xFF8E4E22)],
        MedalTier.silver => const [Color(0xFFFFFFFF), Color(0xFFC9D2E0), Color(0xFF8592A8)],
        MedalTier.gold => const [Color(0xFFFFF3A8), Color(0xFFFFC21A), Color(0xFFC88A00)],
        MedalTier.diamond => const [Color(0xFFBFF6FF), Color(0xFFB59CFF), Color(0xFFFF9EE0), Color(0xFF6FE3FF)],
        MedalTier.none => const [Color(0xFFF1F3F9), Color(0xFFDDE1EC), Color(0xFFC9CEDD)],
      };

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
        final p = poly(5, -math.pi / 2, inner: 0.62, teeth: 2);
        return p;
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
      }
    }
    final metal = _metal(tier);
    final rect = Rect.fromCircle(center: c, radius: r);
    final metalPaint = Paint()
      ..shader = tier == MedalTier.diamond
          ? SweepGradient(colors: [...metal, metal.first]).createShader(rect)
          : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: metal).createShader(rect);

    // Wings or a laurel wreath behind some medals.
    if (style.shape == _Shape.winged) _wings(canvas, c, r, metalPaint);
    if (style.shape == _Shape.wreath) _wreath(canvas, c, r, locked ? const Color(0xFFD5D9E6) : const Color(0xFF3FBF6F));

    final outer = _shapePath(style.shape, c, style.shape == _Shape.winged || style.shape == _Shape.wreath ? r * 0.92 : r);
    canvas.drawPath(outer.shift(Offset(0, s * 0.03)), Paint()..color = Colors.black.withValues(alpha: locked ? 0.08 : 0.2));
    canvas.drawPath(outer, metalPaint);
    final inner = _shapePath(style.shape, c, (style.shape == _Shape.winged || style.shape == _Shape.wreath ? r * 0.92 : r) * 0.78);
    canvas.drawPath(
        inner,
        Paint()
          ..shader = (locked
                  ? const LinearGradient(colors: [Color(0xFFE6E9F2), Color(0xFFD3D8E5)])
                  : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [style.light, style.dark]))
              .createShader(rect));
    // Gloss on the top half.
    canvas.save();
    canvas.clipPath(inner);
    canvas.drawOval(Rect.fromCenter(center: c + Offset(-r * 0.15, -r * 0.55), width: r * 1.5, height: r * 0.8),
        Paint()..color = Colors.white.withValues(alpha: locked ? 0.25 : 0.22));
    canvas.restore();

    // The picture.
    final ink = locked ? const Color(0xFFBCC2D3) : Colors.white;
    canvas.save();
    if (!locked) {
      canvas.save();
      canvas.translate(0, s * 0.02);
      _emblem(canvas, c, r * 0.5, Paint()..color = Colors.black.withValues(alpha: 0.18), style.dark, shadow: true);
      canvas.restore();
    }
    _emblem(canvas, c, r * 0.5, Paint()..color = ink, locked ? const Color(0xFFD3D8E5) : style.dark);
    canvas.restore();

    if (locked) {
      // A little lock: won one day!
      final at = c + Offset(r * 0.62, r * 0.62);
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
    if (tier == MedalTier.diamond) {
      final sparkle = Paint()..color = Colors.white;
      for (final (dx, dy, k) in const [(-0.85, -0.7, 0.2), (0.88, -0.45, 0.14), (0.7, 0.85, 0.16)]) {
        _sparkle(canvas, c + Offset(dx * r, dy * r), r * k, sparkle);
      }
    }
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

  static void _wings(Canvas canvas, Offset c, double r, Paint metal) {
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        canvas.save();
        canvas.translate(c.dx + side * r * (0.66 + i * 0.09), c.dy - r * (0.05 - i * 0.12));
        canvas.rotate(side * (1.1 + i * 0.3));
        canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.3), width: r * 0.26, height: r * (0.62 - i * 0.13)), metal);
        canvas.restore();
      }
    }
  }

  static void _wreath(Canvas canvas, Offset c, double r, Color leaf) {
    final paint = Paint()..color = leaf;
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 6; i++) {
        final a = math.pi / 2 + side * (0.35 + i * 0.4);
        final at = c + Offset(math.cos(a), math.sin(a)) * r * 1.0;
        canvas.save();
        canvas.translate(at.dx, at.dy);
        canvas.rotate(a + side * 0.9);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 0.36, height: r * 0.17), paint);
        canvas.restore();
      }
    }
  }

  /// The kind's picture, about [e] around [c], in [paint]; [accent] picks
  /// out small details (on a white picture).
  void _emblem(Canvas canvas, Offset c, double e, Paint paint, Color accent, {bool shadow = false}) {
    final detail = shadow ? paint : (Paint()..color = accent);
    switch (kind) {
      case MedalKind.streak:
        final flame = Path()
          ..moveTo(c.dx, c.dy + e * 0.95)
          ..cubicTo(c.dx - e * 0.95, c.dy + e * 0.85, c.dx - e * 0.85, c.dy - e * 0.1, c.dx - e * 0.25, c.dy - e * 0.55)
          ..cubicTo(c.dx - e * 0.25, c.dy - e * 0.2, c.dx - e * 0.05, c.dy - e * 0.05, c.dx + e * 0.05, c.dy - e * 0.2)
          ..cubicTo(c.dx + e * 0.05, c.dy - e * 0.55, c.dx + e * 0.1, c.dy - e * 0.8, c.dx + e * 0.05, c.dy - e * 1.0)
          ..cubicTo(c.dx + e * 0.75, c.dy - e * 0.55, c.dx + e * 0.95, c.dy + e * 0.5, c.dx, c.dy + e * 0.95)
          ..close();
        canvas.drawPath(flame, paint);
        canvas.drawOval(Rect.fromCenter(center: c + Offset(0, e * 0.45), width: e * 0.6, height: e * 0.8), detail);
      case MedalKind.perfect:
        canvas.drawPath(_star(c + Offset(0, -e * 0.05), e * 0.62), paint);
        canvas.drawPath(_star(c + Offset(-e * 0.75, e * 0.55), e * 0.3), paint);
        canvas.drawPath(_star(c + Offset(e * 0.75, e * 0.55), e * 0.3), paint);
      case MedalKind.climber:
        final m = Path()
          ..moveTo(c.dx - e * 1.0, c.dy + e * 0.7)
          ..lineTo(c.dx - e * 0.25, c.dy - e * 0.45)
          ..lineTo(c.dx + e * 0.05, c.dy)
          ..lineTo(c.dx + e * 0.4, c.dy - e * 0.3)
          ..lineTo(c.dx + e * 1.0, c.dy + e * 0.7)
          ..close();
        canvas.drawPath(m, paint);
        canvas.drawPath(
            Path()
              ..moveTo(c.dx - e * 0.25, c.dy - e * 0.45)
              ..lineTo(c.dx - e * 0.45, c.dy - e * 0.12)
              ..lineTo(c.dx - e * 0.05, c.dy - e * 0.12)
              ..close(),
            detail);
        canvas.drawLine(c + Offset(-e * 0.25, -e * 0.45), c + Offset(-e * 0.25, -e * 1.05), Paint()
          ..strokeWidth = e * 0.1
          ..strokeCap = StrokeCap.round
          ..color = paint.color);
        canvas.drawPath(
            Path()
              ..moveTo(c.dx - e * 0.22, c.dy - e * 1.05)
              ..lineTo(c.dx + e * 0.3, c.dy - e * 0.88)
              ..lineTo(c.dx - e * 0.22, c.dy - e * 0.7)
              ..close(),
            paint);
      case MedalKind.popper:
        for (final (dx, dy, k) in const [(-0.3, 0.2, 0.55), (0.45, -0.3, 0.4), (0.5, 0.55, 0.28)]) {
          final at = c + Offset(dx * e, dy * e);
          canvas.drawCircle(at, e * k, paint);
          if (!shadow) canvas.drawCircle(at + Offset(-e * k * 0.35, -e * k * 0.35), e * k * 0.25, detail);
        }
      case MedalKind.chains:
        final ring = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = e * 0.24
          ..color = paint.color;
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(-math.pi / 4);
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-e * 0.42, 0), width: e * 1.0, height: e * 0.6), Radius.circular(e * 0.3)),
            ring);
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(e * 0.42, 0), width: e * 1.0, height: e * 0.6), Radius.circular(e * 0.3)),
            ring);
        canvas.restore();
      case MedalKind.scorer:
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(math.pi / 4);
        final body = Path()
          ..moveTo(0, -e * 1.0)
          ..quadraticBezierTo(e * 0.45, -e * 0.5, e * 0.32, e * 0.45)
          ..lineTo(-e * 0.32, e * 0.45)
          ..quadraticBezierTo(-e * 0.45, -e * 0.5, 0, -e * 1.0)
          ..close();
        for (final side in [-1.0, 1.0]) {
          canvas.drawPath(
              Path()
                ..moveTo(side * e * 0.3, 0)
                ..lineTo(side * e * 0.62, e * 0.5)
                ..lineTo(side * e * 0.28, e * 0.42)
                ..close(),
              paint);
        }
        canvas.drawPath(body, paint);
        canvas.drawPath(
            Path()
              ..moveTo(-e * 0.2, e * 0.48)
              ..quadraticBezierTo(0, e * 1.05, e * 0.2, e * 0.48)
              ..close(),
            paint);
        canvas.drawCircle(Offset(0, -e * 0.3), e * 0.16, detail);
        canvas.restore();
      case MedalKind.daily:
        final card = RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, e * 0.1), width: e * 1.6, height: e * 1.4), Radius.circular(e * 0.22));
        canvas.drawRRect(card, paint);
        canvas.drawRect(Rect.fromLTWH(card.left, card.top + e * 0.3, card.width, e * 0.08), detail);
        for (final side in [-1.0, 1.0]) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(side * e * 0.45, -e * 0.62), width: e * 0.16, height: e * 0.42),
                  Radius.circular(e * 0.08)),
              paint);
        }
        canvas.drawPath(_heart(c + Offset(0, e * 0.38), e * 0.3), detail);
      case MedalKind.champion:
        final cup = Path()
          ..moveTo(c.dx - e * 0.62, c.dy - e * 0.85)
          ..lineTo(c.dx + e * 0.62, c.dy - e * 0.85)
          ..quadraticBezierTo(c.dx + e * 0.62, c.dy + e * 0.15, c.dx, c.dy + e * 0.25)
          ..quadraticBezierTo(c.dx - e * 0.62, c.dy + e * 0.15, c.dx - e * 0.62, c.dy - e * 0.85)
          ..close();
        canvas.drawPath(cup, paint);
        final handle = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = e * 0.13
          ..color = paint.color;
        for (final side in [-1.0, 1.0]) {
          canvas.drawArc(Rect.fromCenter(center: c + Offset(side * e * 0.62, -e * 0.45), width: e * 0.55, height: e * 0.55),
              side < 0 ? math.pi * 0.5 : -math.pi * 0.5, math.pi, false, handle);
        }
        canvas.drawRect(Rect.fromCenter(center: c + Offset(0, e * 0.45), width: e * 0.2, height: e * 0.4), paint);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, e * 0.75), width: e * 0.9, height: e * 0.25), Radius.circular(e * 0.08)),
            paint);
        canvas.drawPath(_star(c + Offset(0, -e * 0.38), e * 0.24), detail);
      case MedalKind.clean:
        canvas.drawPath(_heart(c + Offset(0, e * 0.05), e * 0.85), paint);
        canvas.drawPath(
            Path()
              ..moveTo(c.dx - e * 0.38, c.dy - e * 0.05)
              ..lineTo(c.dx - e * 0.08, c.dy + e * 0.25)
              ..lineTo(c.dx + e * 0.42, c.dy - e * 0.3),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = e * 0.18
              ..color = detail.color);
      case MedalKind.fever:
        final bolt = Path()
          ..moveTo(c.dx + e * 0.2, c.dy - e * 1.0)
          ..lineTo(c.dx - e * 0.55, c.dy + e * 0.15)
          ..lineTo(c.dx - e * 0.05, c.dy + e * 0.15)
          ..lineTo(c.dx - e * 0.25, c.dy + e * 1.0)
          ..lineTo(c.dx + e * 0.6, c.dy - e * 0.2)
          ..lineTo(c.dx + e * 0.08, c.dy - e * 0.2)
          ..close();
        canvas.drawPath(bolt, paint);
      case MedalKind.collector:
        final box = RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, e * 0.3), width: e * 1.7, height: e * 0.9), Radius.circular(e * 0.12));
        canvas.drawRRect(box, paint);
        final lid = Path()
          ..moveTo(c.dx - e * 0.85, c.dy - e * 0.1)
          ..quadraticBezierTo(c.dx, c.dy - e * 0.95, c.dx + e * 0.85, c.dy - e * 0.1)
          ..close();
        canvas.drawPath(lid, paint);
        canvas.drawRect(Rect.fromLTWH(c.dx - e * 0.85, c.dy - e * 0.12, e * 1.7, e * 0.08), detail);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, e * 0.12), width: e * 0.3, height: e * 0.36), Radius.circular(e * 0.06)),
            detail);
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
