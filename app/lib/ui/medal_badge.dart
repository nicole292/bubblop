import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../progress/medals.dart';
import 'type.dart';

/// A medal: a shiny coin in its tier's metal (bronze, silver, gold, or a
/// cut diamond) on a ribbon, with the medal's picture in the middle. A
/// locked medal is a pale grey outline.
class MedalBadge extends StatelessWidget {
  const MedalBadge({super.key, required this.kind, required this.tier, this.size = 64, this.ribbon = true});
  final MedalKind kind;
  final MedalTier tier;
  final double size;
  final bool ribbon;

  @override
  Widget build(BuildContext context) {
    final locked = tier == MedalTier.none;
    return SizedBox(
      width: size,
      height: size * (ribbon ? 1.18 : 1),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          CustomPaint(size: Size(size, size * (ribbon ? 1.18 : 1)), painter: _MedalPainter(tier, ribbon: ribbon)),
          Positioned(
            bottom: size * 0.24,
            child: Icon(
              kind.icon,
              size: size * 0.4,
              color: locked ? const Color(0xFFAEB4C8) : Colors.white,
              shadows: locked ? null : [Shadow(color: Colors.black.withValues(alpha: 0.3), offset: Offset(0, size * 0.02), blurRadius: 2)],
            ),
          ),
        ],
      ),
    );
  }
}

class _MedalPainter extends CustomPainter {
  _MedalPainter(this.tier, {required this.ribbon});
  final MedalTier tier;
  final bool ribbon;

  static const _ribbons = {
    MedalTier.bronze: [Color(0xFF3FA9F5), Color(0xFF1E78C8)],
    MedalTier.silver: [Color(0xFF2EC9A0), Color(0xFF1FA383)],
    MedalTier.gold: [Color(0xFFFF5C8A), Color(0xFFD9406E)],
    MedalTier.diamond: [Color(0xFF9B7BFF), Color(0xFF6A4BE0)],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, size.height - s / 2);
    final r = s * 0.42;
    final locked = tier == MedalTier.none;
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
    if (locked) {
      canvas.drawCircle(c, r, Paint()..color = const Color(0xFFEEF0F7));
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.04
            ..color = const Color(0xFFD5D9E6));
      return;
    }
    final rect = Rect.fromCircle(center: c, radius: r);
    final base = tier.color;
    final light = Color.lerp(base, Colors.white, 0.55)!;
    final dark = Color.lerp(base, Colors.black, 0.3)!;
    canvas.drawCircle(c + Offset(0, s * 0.03), r, Paint()..color = Colors.black.withValues(alpha: 0.18));
    if (tier == MedalTier.diamond) {
      // A cut gem: facets around a bright middle.
      const facets = 8;
      for (var i = 0; i < facets; i++) {
        final a0 = i * math.pi * 2 / facets - math.pi / 2;
        final a1 = (i + 1) * math.pi * 2 / facets - math.pi / 2;
        final p = Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(c.dx + math.cos(a0) * r, c.dy + math.sin(a0) * r)
          ..lineTo(c.dx + math.cos(a1) * r, c.dy + math.sin(a1) * r)
          ..close();
        canvas.drawPath(
            p, Paint()..color = Color.lerp(const Color(0xFF6FE3FF), i.isEven ? Colors.white : const Color(0xFF3A6BE0), i.isEven ? 0.35 : 0.3)!);
      }
    } else {
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [light, base, dark],
            ).createShader(rect));
    }
    // A raised inner rim.
    canvas.drawCircle(
        c,
        r * 0.8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.03
          ..color = Colors.white.withValues(alpha: 0.45));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.035
          ..color = dark);
    // Shine.
    canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.9),
        math.pi * 1.1,
        math.pi * 0.45,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = s * 0.05
          ..color = Colors.white.withValues(alpha: 0.7));
  }

  @override
  bool shouldRepaint(_MedalPainter old) => old.tier != tier || old.ribbon != ribbon;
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
