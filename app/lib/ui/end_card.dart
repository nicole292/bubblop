import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import 'type.dart';
import 'undo_button.dart' show UndoPrice;

/// The end-of-round card: white, very round, with a little bubbly sky
/// across its top (glossy bubbles in the game's own ball colours) for the
/// player's character to peek out of. No accent colour of its own, so it
/// never clashes with whatever colour the character is.
class EndCard extends StatelessWidget {
  const EndCard({super.key, required this.child});
  final Widget child;

  static const radius = 34.0;
  static const skyHeight = 92.0;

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
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: skyHeight,
              child: CustomPaint(painter: _BubbleSkyPainter()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

/// A soft sky that fades into the card, with a scatter of glossy bubbles.
class _BubbleSkyPainter extends CustomPainter {
  const _BubbleSkyPainter();

  // Where the bubbles sit (fractions of the width / height) and their size
  // (fraction of the height). Kept clear of the middle, where the
  // character is.
  static const _bubbles = [
    (0.07, 0.30, 0.16),
    (0.17, 0.62, 0.10),
    (0.21, 0.16, 0.07),
    (0.31, 0.24, 0.10),
    (0.69, 0.22, 0.11),
    (0.76, 0.20, 0.08),
    (0.84, 0.60, 0.10),
    (0.93, 0.30, 0.15),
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
          colors: dark
              ? [const Color(0xFF2B3478), Palette.card]
              : [const Color(0xFFDDEFFF), Palette.card],
        ).createShader(rect),
    );
    final colors = Palette.balls;
    for (var i = 0; i < _bubbles.length; i++) {
      final (fx, fy, fr) = _bubbles[i];
      final c = Offset(fx * size.width, fy * size.height);
      final r = fr * size.height;
      final color = colors[i % colors.length];
      final ball = Rect.fromCircle(center: c, radius: r);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: [Color.lerp(color, Colors.white, 0.45)!, color],
          ).createShader(ball),
      );
      // The shine.
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(-r * 0.32, -r * 0.38),
          width: r * 0.55,
          height: r * 0.32,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.75),
      );
    }
    // A few tiny sparkles between them.
    final sparkle = Paint()..color = Colors.white.withValues(alpha: dark ? 0.5 : 0.9);
    for (final (fx, fy) in const [(0.12, 0.12), (0.4, 0.2), (0.6, 0.16), (0.88, 0.08)]) {
      final c = Offset(fx * size.width, fy * size.height);
      final s = size.height * 0.05;
      final p = Path();
      for (var k = 0; k < 8; k++) {
        final a = -math.pi / 2 + k * math.pi / 4;
        final d = k.isEven ? s : s * 0.3;
        final q = c + Offset(math.cos(a) * d, math.sin(a) * d);
        k == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(p..close(), sparkle);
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
    return FittedBox(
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
  }
}

/// One number in a soft tile, with what it is under it.
class EndStat extends StatelessWidget {
  const EndStat({super.key, required this.value, required this.label, this.icon, this.highlight = false});
  final Widget value;
  final String label;
  final Widget? icon;

  /// A new best: a gold rim and a warm tint.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFFFF6DA) : Palette.well,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: highlight ? Palette.gold : Colors.transparent, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[icon!, const SizedBox(width: 6)],
              Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: value)),
            ],
          ),
          const SizedBox(height: 2),
          Text(label, style: PopType.of(12, 900, color: Palette.inkSoft, spacing: 0.6)),
        ],
      ),
    );
  }
}

/// A round white bubble button with a word under it, for the actions under
/// the big button (Home, Replay, Levels, Undo). An optional [tag] sits on
/// its top-right, like the undo price.
class BubbleAction extends StatefulWidget {
  const BubbleAction({super.key, required this.icon, required this.label, required this.onTap, this.tag});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? tag;

  @override
  State<BubbleAction> createState() => _BubbleActionState();
}

class _BubbleActionState extends State<BubbleAction> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 90),
                  width: 54,
                  height: 54,
                  margin: EdgeInsets.only(top: _down ? 3 : 0, bottom: _down ? 0 : 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Palette.card, Palette.well],
                    ),
                    border: Border.all(color: Palette.pipEmpty, width: 1.5),
                    boxShadow: [
                      BoxShadow(color: Palette.pipEmpty, offset: Offset(0, _down ? 0 : 3)),
                    ],
                  ),
                  child: Icon(widget.icon, color: Palette.ink, size: 26),
                ),
                if (widget.tag != null) Positioned(right: -10, top: -6, child: IgnorePointer(child: widget.tag!)),
              ],
            ),
            const SizedBox(height: 4),
            Text(widget.label, style: PopType.of(12, 900, color: Palette.inkSoft)),
          ],
        ),
      ),
    );
  }
}

/// Undo as a bubble action, with its price (FREE or coins) on the corner.
class UndoBubble extends StatelessWidget {
  const UndoBubble({super.key, required this.cost, required this.onTap});
  final int cost;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => BubbleAction(
    icon: Icons.undo_rounded,
    label: 'Undo',
    onTap: onTap,
    tag: UndoPrice(cost: cost, size: 0.85),
  );
}

/// A row of bubble actions, evenly spaced.
class BubbleActions extends StatelessWidget {
  const BubbleActions({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(width: 26),
        children[i],
      ],
    ],
  );
}
