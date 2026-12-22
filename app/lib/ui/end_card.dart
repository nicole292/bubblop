import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import 'type.dart';
import 'undo_button.dart' show UndoPrice;

/// The end-of-round card: white, very round, with a little bubbly sky
/// across its top (glossy bubbles in the game's own ball colours, gently
/// floating, over a soft cloud edge) for the player's character to peek out
/// of. No accent colour of its own, so it never clashes with whatever
/// colour the character is.
class EndCard extends StatelessWidget {
  const EndCard({super.key, required this.child});
  final Widget child;

  static const radius = 34.0;
  static const skyHeight = 66.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Palette.card,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(color: Color(0x553A2D9E), blurRadius: 34, offset: Offset(0, 14)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: [
            const Positioned(left: 0, right: 0, top: 0, height: skyHeight, child: _BubbleSky()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, skyHeight - 4, 20, 18),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

/// The sky strip, its bubbles bobbing slowly (still when the system asks
/// for less motion).
class _BubbleSky extends StatefulWidget {
  const _BubbleSky();

  @override
  State<_BubbleSky> createState() => _BubbleSkyState();
}

class _BubbleSkyState extends State<_BubbleSky> with SingleTickerProviderStateMixin {
  late final _float = AnimationController(vsync: this, duration: const Duration(seconds: 5));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _BubbleSkyPainter(_float));
}

/// A soft sky with a row of puffy clouds along its bottom edge and a
/// scatter of glossy bubbles.
class _BubbleSkyPainter extends CustomPainter {
  _BubbleSkyPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  // Where the bubbles sit (fractions of the width / height), their size
  // (fraction of the height) and their phase. Kept clear of the middle,
  // where the character is.
  static const _bubbles = [
    (0.07, 0.34, 0.20, 0.0),
    (0.17, 0.66, 0.12, 0.4),
    (0.23, 0.22, 0.09, 0.7),
    (0.31, 0.44, 0.13, 0.2),
    (0.69, 0.40, 0.14, 0.9),
    (0.77, 0.18, 0.09, 0.5),
    (0.84, 0.62, 0.12, 0.3),
    (0.93, 0.32, 0.19, 0.8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final dark = Palette.dark;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? const [Color(0xFF2B3478), Color(0xFF34408C)] : const [Color(0xFFCFE8FF), Color(0xFFE6F3FF)],
        ).createShader(rect),
    );
    final colors = Palette.balls;
    for (var i = 0; i < _bubbles.length; i++) {
      final (fx, fy, fr, phase) = _bubbles[i];
      final bob = math.sin((t.value + phase) * 2 * math.pi) * size.height * 0.05;
      final c = Offset(fx * size.width, fy * size.height + bob);
      final r = fr * size.height;
      final color = colors[i % colors.length];
      final ball = Rect.fromCircle(center: c, radius: r);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: [Color.lerp(color, Colors.white, 0.45 * Palette.shine)!, color],
          ).createShader(ball),
      );
      canvas.drawOval(
        Rect.fromCenter(center: c + Offset(-r * 0.32, -r * 0.38), width: r * 0.55, height: r * 0.32),
        Paint()..color = Colors.white.withValues(alpha: 0.75 * Palette.shine),
      );
    }
    // Tiny sparkles that twinkle.
    for (final (fx, fy, phase) in const [(0.13, 0.12, 0.1), (0.4, 0.2, 0.6), (0.6, 0.14, 0.3), (0.88, 0.1, 0.8)]) {
      final tw = 0.5 + 0.5 * math.sin((t.value * 2 + phase) * 2 * math.pi);
      final c = Offset(fx * size.width, fy * size.height);
      final s = size.height * (0.04 + 0.03 * tw);
      final p = Path();
      for (var k = 0; k < 8; k++) {
        final a = -math.pi / 2 + k * math.pi / 4;
        final d = k.isEven ? s : s * 0.3;
        final q = c + Offset(math.cos(a) * d, math.sin(a) * d);
        k == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(p..close(), Paint()..color = Colors.white.withValues(alpha: (dark ? 0.5 : 0.95) * (0.4 + 0.6 * tw)));
    }
    // Puffy clouds along the bottom, in the card's colour, so the sky
    // melts into the card.
    final cloud = Paint()..color = Palette.card;
    final puffs = (size.width / 34).ceil() + 1;
    final step = size.width / (puffs - 1);
    for (var i = 0; i < puffs; i++) {
      final big = i.isEven;
      canvas.drawCircle(Offset(i * step, size.height + (big ? 2 : 6)), big ? 20 : 15, cloud);
    }
  }

  @override
  bool shouldRepaint(_BubbleSkyPainter old) => false;
}

/// A small heading over the title ("LEVEL 5", "CLASSIC").
class EndKicker extends StatelessWidget {
  const EndKicker(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: PopType.of(13, 1000, color: Palette.inkSoft, spacing: 2));
}

/// The big title, like a sticker: a thick white edge and a soft shadow.
class EndTitle extends StatelessWidget {
  const EndTitle(this.text, {super.key, this.color, this.size = 38});
  final String text;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final base = PopType.of(size, 1000).copyWith(height: 1.1);
    final title = FittedBox(
      fit: BoxFit.scaleDown,
      child: Stack(
        children: [
          Text(
            text,
            style: base.copyWith(
              color: null,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = size * 0.22
                ..strokeJoin = StrokeJoin.round
                ..color = Palette.card,
              shadows: const [Shadow(color: Color(0x332B2340), blurRadius: 8, offset: Offset(0, 4))],
            ),
          ),
          Text(text, style: base.copyWith(color: color ?? Palette.ink)),
        ],
      ),
    );
    // Pops in with a little bounce, just after the card lands.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: const Interval(0.3, 1, curve: Curves.elasticOut),
      builder: (context, v, child) => Transform.scale(scale: 0.5 + 0.5 * v, child: child),
      child: title,
    );
  }
}

/// One number in a soft tile, with a small icon and what it is under it.
/// Tiles side by side share one number style, so they always match.
class EndStat extends StatelessWidget {
  const EndStat({super.key, required this.value, required this.label, required this.icon, this.highlight = false});

  /// The number, as text (see [EndStat.numberStyle]).
  final Widget value;
  final String label;
  final IconData icon;

  /// A new best: a gold rim, a warm tint and a soft glow.
  final bool highlight;

  static TextStyle get numberStyle => PopType.of(28, 1000, numbers: true).copyWith(height: 1.15);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFFFF6DA) : Palette.well,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: highlight ? Palette.gold : Colors.transparent, width: 2),
        boxShadow: highlight ? [BoxShadow(color: Palette.gold.withValues(alpha: 0.35), blurRadius: 14)] : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(fit: BoxFit.scaleDown, child: value),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: Palette.gold),
              const SizedBox(width: 4),
              Text(label, style: PopType.of(11, 1000, color: Palette.inkSoft, spacing: 1.2)),
            ],
          ),
        ],
      ),
    );
  }
}

/// A wide, light second-choice button (Home, Undo, Levels, Replay): white
/// with a soft lip, icon and word side by side, and an optional [tag] on its
/// top-right corner (the undo price).
class EndAction extends StatefulWidget {
  const EndAction({super.key, required this.icon, required this.label, required this.onTap, this.tag});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? tag;

  @override
  State<EndAction> createState() => _EndActionState();
}

class _EndActionState extends State<EndAction> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    const lip = 4.0;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) {
          setState(() => _down = false);
          widget.onTap();
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              height: 50 + lip,
              child: AnimatedPadding(
                duration: const Duration(milliseconds: 80),
                padding: EdgeInsets.only(top: _down ? lip : 0, bottom: _down ? 0 : lip),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Palette.card,
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(color: Palette.pipEmpty, width: 2),
                    boxShadow: [BoxShadow(color: Palette.pipEmpty, offset: Offset(0, _down ? 0 : lip))],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(widget.icon, color: Palette.ink, size: 20),
                      const SizedBox(width: 6),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(widget.label, style: PopType.of(15, 1000, color: Palette.ink)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (widget.tag != null) Positioned(right: -6, top: -9, child: IgnorePointer(child: widget.tag!)),
          ],
        ),
      ),
    );
  }
}

/// Undo as a wide second-choice button, with its price (FREE or coins) on
/// the corner.
class UndoAction extends StatelessWidget {
  const UndoAction({super.key, required this.cost, required this.onTap});
  final int cost;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => EndAction(
    icon: Icons.undo_rounded,
    label: 'Undo',
    onTap: onTap,
    tag: UndoPrice(cost: cost, size: 0.85),
  );
}

/// The second-choice buttons under the big one, sharing the card's width.
class EndActions extends StatelessWidget {
  const EndActions({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(width: 10),
        Expanded(child: children[i]),
      ],
    ],
  );
}

/// A soft gold glow behind the win's stars.
class StarGlow extends StatelessWidget {
  const StarGlow({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        // Half the box's height: fully faded by its top and bottom edges.
        radius: 0.5,
        colors: [Palette.gold.withValues(alpha: 0.38), Palette.gold.withValues(alpha: 0)],
      ),
    ),
    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14), child: child),
  );
}
