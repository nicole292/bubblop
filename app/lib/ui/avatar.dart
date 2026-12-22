import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../progress/extras.dart';
import 'avatar_maker.dart';
import 'characters.dart';

/// A player's picture: their built character ([AvatarLook], saved as text) in
/// its round backdrop, inside the frame they chose (bought with coins).
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, required this.avatar, this.frame, required this.size, this.expression = Expression.happy});

  /// A saved [AvatarLook] ("@0a3…"; old saves like "fox" still work).
  final String avatar;
  final NameFrame? frame;
  final double size;
  final Expression expression;

  @override
  Widget build(BuildContext context) {
    // The face fills less of the picture when a frame needs the room.
    final inner = size * (frame == null ? 0.88 : 0.74);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: inner,
            height: inner,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 4, offset: const Offset(0, 2))],
            ),
            child: AvatarFace(look: AvatarLook.parse(avatar), size: inner, expression: expression),
          ),
          IgnorePointer(child: CustomPaint(size: Size.square(size), painter: FramePainter(frame, inner: inner / size))),
        ],
      ),
    );
  }
}

/// The ring around the picture. No frame: a thin white ring. Every frame is
/// a chunky, shaded ring with its own decorations around it.
class FramePainter extends CustomPainter {
  FramePainter(this.frame, {this.inner = 0.74});
  final NameFrame? frame;

  /// The face's size, as a share of the whole picture.
  final double inner;

  static Path _star(Offset at, double s, {int points = 5, double dent = 0.45}) {
    final p = Path();
    for (var i = 0; i < points * 2; i++) {
      final a = -math.pi / 2 + i * math.pi / points;
      final d = i.isEven ? s : s * dent;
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
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final frame = this.frame;
    final faceR = size.width * inner / 2;
    if (frame == null) {
      canvas.drawCircle(
          c,
          faceR,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = size.width * 0.04
            ..color = Colors.white);
      return;
    }
    final w = size.width * 0.1;
    final r = faceR + w * 0.42;
    final rect = Rect.fromCircle(center: c, radius: r);
    final s = size.width;

    /// The ring: [colors] around, with a darker edge on both sides and a
    /// shine across the top left, so it looks round.
    void ring(List<Color> colors, {Color? edge, double width = 1}) {
      final ww = w * width;
      canvas.drawCircle(
          c + Offset(0, ww * 0.12),
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = ww + 2
            ..color = (edge ?? Colors.black).withValues(alpha: 0.25));
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = ww
            ..shader = SweepGradient(colors: [...colors, colors.first], transform: const GradientRotation(-math.pi / 2))
                .createShader(rect));
      canvas.drawArc(
          Rect.fromCircle(center: c, radius: r - ww * 0.12),
          math.pi * 1.05,
          math.pi * 0.55,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = ww * 0.28
            ..color = Colors.white.withValues(alpha: 0.6 * Palette.shine));
      if (edge != null) {
        for (final rr in [r - ww / 2, r + ww / 2]) {
          canvas.drawCircle(
              c,
              rr,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = s * 0.008
                ..color = edge);
        }
      }
    }

    Offset around(double turns, [double? radius]) {
      final a = -math.pi / 2 + turns * math.pi * 2;
      return c + Offset(math.cos(a), math.sin(a)) * (radius ?? r);
    }

    void gem(Offset at, double k, Color color) {
      final g = Path()
        ..moveTo(at.dx, at.dy - k)
        ..lineTo(at.dx + k * 0.8, at.dy)
        ..lineTo(at.dx, at.dy + k)
        ..lineTo(at.dx - k * 0.8, at.dy)
        ..close();
      canvas.drawPath(g, Paint()..color = color);
      canvas.drawPath(
          g,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.008
            ..color = Colors.white);
      canvas.drawCircle(at + Offset(-k * 0.25, -k * 0.3), k * 0.18, Paint()..color = Colors.white.withValues(alpha: 0.9));
    }

    const goldColors = [Color(0xFFFFE27A), Color(0xFFF2A900), Color(0xFFFFF3B8), Color(0xFFE09A00), Color(0xFFFFD45C), Color(0xFFE09A00)];

    switch (frame) {
      case NameFrame.gold:
        ring(goldColors, edge: const Color(0xFFB87800));
        // Beads all the way round, and a ruby on top.
        for (var i = 0; i < 16; i++) {
          canvas.drawCircle(around(i / 16), w * 0.14, Paint()..color = const Color(0xFFFFF7D1));
        }
        gem(around(0), w * 0.7, const Color(0xFFE8344E));
      case NameFrame.crown:
        ring(goldColors, edge: const Color(0xFFB87800), width: 1.15);
        for (var i = 0; i < 8; i++) {
          gem(around(i / 8 + 1 / 16), w * 0.32, const [Color(0xFF3FA9F5), Color(0xFF2EC9A0), Color(0xFFE8344E), Color(0xFF9B59F6)][i % 4]);
        }
        // A crown on top.
        final k = s * 0.36;
        final top = c.dy - r - k * 0.62;
        final left = c.dx - k / 2;
        final crown = Path()
          ..moveTo(left, top + k * 0.66)
          ..lineTo(left - k * 0.05, top + k * 0.12)
          ..lineTo(left + k * 0.27, top + k * 0.4)
          ..lineTo(left + k * 0.5, top - k * 0.05)
          ..lineTo(left + k * 0.73, top + k * 0.4)
          ..lineTo(left + k * 1.05, top + k * 0.12)
          ..lineTo(left + k, top + k * 0.66)
          ..close();
        canvas.drawPath(
            crown,
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF3B8), Color(0xFFF2A900)],
              ).createShader(crown.getBounds()));
        canvas.drawPath(
            crown,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.012
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0xFFB87800));
        for (final dx in [-0.05, 0.5, 1.05]) {
          canvas.drawCircle(Offset(left + k * dx, top + (dx == 0.5 ? -k * 0.05 : k * 0.12)), k * 0.07, Paint()..color = const Color(0xFFFFF3B8));
        }
        canvas.drawCircle(Offset(c.dx, top + k * 0.45), k * 0.09, Paint()..color = const Color(0xFFE8344E));
      case NameFrame.ice:
        ring(const [Color(0xFFE6F7FF), Color(0xFF7FD0FF), Color(0xFFFFFFFF), Color(0xFF4FB6F0)], edge: const Color(0xFF3A8FD0));
        // Crystal shards sticking out.
        for (var i = 0; i < 9; i++) {
          final t = i / 9;
          final a = -math.pi / 2 + t * math.pi * 2;
          final dir = Offset(math.cos(a), math.sin(a));
          final side = Offset(-dir.dy, dir.dx);
          final len = w * (i.isEven ? 1.3 : 0.9);
          final base = c + dir * (r + w * 0.3);
          final shard = Path()
            ..moveTo(base.dx + side.dx * w * 0.28, base.dy + side.dy * w * 0.28)
            ..lineTo(base.dx + dir.dx * len, base.dy + dir.dy * len)
            ..lineTo(base.dx - side.dx * w * 0.28, base.dy - side.dy * w * 0.28)
            ..close();
          canvas.drawPath(shard, Paint()..color = const Color(0xFFBDE8FF));
          canvas.drawPath(
              shard,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = s * 0.008
                ..color = Colors.white);
        }
      case NameFrame.fire:
        // Flames licking up all the way round, bigger at the top.
        for (var layer = 0; layer < 2; layer++) {
          final color = layer == 0 ? const Color(0xFFFF6A1A) : const Color(0xFFFFC93C);
          for (var i = 0; i < 14; i++) {
            final t = i / 14;
            final a = -math.pi / 2 + t * math.pi * 2;
            final dir = Offset(math.cos(a), math.sin(a));
            final side = Offset(-dir.dy, dir.dx);
            final up = 0.5 + 0.5 * math.cos(t * math.pi * 2); // 1 at the top
            final len = w * (0.9 + up * 1.1) * (layer == 0 ? 1 : 0.6);
            final base = c + dir * r;
            final tip = base + dir * len + side * w * 0.25;
            canvas.drawPath(
              Path()
                ..moveTo(base.dx + side.dx * w * 0.5, base.dy + side.dy * w * 0.5)
                ..quadraticBezierTo(tip.dx + side.dx * w * 0.3, tip.dy + side.dy * w * 0.3, tip.dx, tip.dy)
                ..quadraticBezierTo(base.dx - side.dx * w * 0.1 + dir.dx * len * 0.4, base.dy - side.dy * w * 0.1 + dir.dy * len * 0.4,
                    base.dx - side.dx * w * 0.5, base.dy - side.dy * w * 0.5)
                ..close(),
              Paint()..color = color,
            );
          }
        }
        ring(const [Color(0xFFFFD23F), Color(0xFFFF6A1A), Color(0xFFE8344E), Color(0xFFFF8A1A)], edge: const Color(0xFFB0202E));
      case NameFrame.candy:
        // A twisted candy-cane ring with gumdrops.
        canvas.drawCircle(
            c,
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = w
              ..color = Colors.white);
        canvas.save();
        canvas.clipPath(Path()
          ..fillType = PathFillType.evenOdd
          ..addOval(Rect.fromCircle(center: c, radius: r + w / 2))
          ..addOval(Rect.fromCircle(center: c, radius: r - w / 2)));
        for (var i = 0; i < 18; i++) {
          final t = i / 18;
          final p0 = around(t, r - w);
          final p1 = around(t + 0.03, r + w);
          canvas.drawLine(
              p0,
              p1,
              Paint()
                ..strokeWidth = w * 0.42
                ..color = const Color(0xFFFF4D7E));
        }
        canvas.restore();
        ring(const [Color(0x00FFFFFF), Color(0x00FFFFFF)], edge: const Color(0xFFD02E5E));
        for (var i = 0; i < 4; i++) {
          final at = around(i / 4 + 0.125, r + w * 0.15);
          final col = const [Color(0xFF2EC9A0), Color(0xFFFFB020), Color(0xFF9B59F6), Color(0xFF3FA9F5)][i];
          canvas.drawOval(Rect.fromCenter(center: at, width: w * 1.1, height: w * 0.95), Paint()..color = col);
          canvas.drawCircle(at + Offset(-w * 0.18, -w * 0.18), w * 0.14, Paint()..color = Colors.white.withValues(alpha: 0.8));
        }
      case NameFrame.rainbow:
        ring(const [
          Color(0xFFFF4757),
          Color(0xFFFFA62B),
          Color(0xFFFFE066),
          Color(0xFF2ED573),
          Color(0xFF1E90FF),
          Color(0xFF9B59F6),
        ], width: 1.15);
        // Two fluffy clouds at the bottom.
        for (final side in [-1.0, 1.0]) {
          final at = c + Offset(side * r * 0.72, r * 0.72);
          for (final (dx, dy, k) in const [(-0.5, 0.1, 0.5), (0.0, -0.2, 0.62), (0.5, 0.1, 0.5)]) {
            canvas.drawCircle(at + Offset(dx * w * 1.2, dy * w * 1.2), k * w * 1.1, Paint()..color = Colors.white);
          }
        }
      case NameFrame.hearts:
        ring(const [Color(0xFFFFB3CF), Color(0xFFFF6FA5), Color(0xFFFFC7DC), Color(0xFFFF5C8A)], edge: const Color(0xFFD02E6E));
        for (var i = 0; i < 8; i++) {
          final at = around(i / 8);
          canvas.drawPath(_heart(at, w * (i == 0 ? 0.62 : 0.42)), Paint()..color = i.isEven ? const Color(0xFFE8174A) : Colors.white);
        }
      case NameFrame.flowers:
        ring(const [Color(0xFF8BE38A), Color(0xFF4FB848), Color(0xFF9EEB8C), Color(0xFF3FA03A)], edge: const Color(0xFF2E7A2A));
        const petals = [Color(0xFFFF8FB8), Color(0xFFFFD23F), Color(0xFFB59CFF), Color(0xFFFFFFFF), Color(0xFFFF8A65)];
        for (var i = 0; i < 7; i++) {
          final at = around(i / 7 + 0.07);
          final col = petals[i % petals.length];
          for (var k = 0; k < 5; k++) {
            final pa = k * math.pi * 2 / 5 + i;
            canvas.drawCircle(at + Offset(math.cos(pa), math.sin(pa)) * w * 0.32, w * 0.3, Paint()..color = col);
          }
          canvas.drawCircle(at, w * 0.22, Paint()..color = const Color(0xFFFFB020));
        }
      case NameFrame.stars:
        ring(const [Color(0xFF2B3480), Color(0xFF4A3FA0), Color(0xFF1E2A6E), Color(0xFF5B3FD9)], edge: const Color(0xFF141A4A));
        for (var i = 0; i < 10; i++) {
          final at = around(i / 10);
          canvas.drawPath(_star(at, w * (i == 0 ? 0.75 : (i.isEven ? 0.45 : 0.3))), Paint()..color = const Color(0xFFFFD23F));
        }
      case NameFrame.neon:
        // Two glowing tubes, pink and cyan.
        for (final (rr, col) in [(r + w * 0.25, const Color(0xFFFF4DD8)), (r - w * 0.25, const Color(0xFF3DF2FF))]) {
          canvas.drawCircle(
              c,
              rr,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = w * 0.55
                ..color = col.withValues(alpha: 0.55)
                ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.35));
          canvas.drawCircle(
              c,
              rr,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = w * 0.28
                ..color = Color.lerp(col, Colors.white, 0.5)!);
        }
    }
  }

  @override
  bool shouldRepaint(FramePainter old) => old.frame != frame || old.inner != inner;
}

/// A result card with the player's character peeking over its top edge,
/// bobbing gently: happy on a win, sad on a loss, amazed at a new best.
class BuddyCard extends StatefulWidget {
  const BuddyCard({
    super.key,
    required this.avatar,
    this.frame,
    required this.expression,
    required this.child,
    this.size = 92,
  });

  final String avatar;
  final NameFrame? frame;
  final Expression expression;
  final double size;

  /// The card itself (with its own decoration).
  final Widget child;

  @override
  State<BuddyCard> createState() => _BuddyCardState();
}

class _BuddyCardState extends State<BuddyCard> with SingleTickerProviderStateMixin {
  late final _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Padding(padding: EdgeInsets.only(top: s * 0.62), child: widget.child),
        AnimatedBuilder(
          animation: _bob,
          builder: (context, child) {
            final t = Curves.easeInOut.transform(_bob.value);
            // Sad: droops side to side. Otherwise: hops.
            return widget.expression == Expression.sad
                ? Transform.rotate(angle: (t - 0.5) * 0.12, child: child)
                : Transform.translate(offset: Offset(0, -t * 6), child: child);
          },
          child: PlayerAvatar(avatar: widget.avatar, frame: widget.frame, size: s, expression: widget.expression),
        ),
      ],
    );
  }
}
