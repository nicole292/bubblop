import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import 'glass.dart';
import 'type.dart';

/// The undo colour: the game's purple, unlike any power-up.
const undoColor = Color(0xFF7B5CFF);
const _undoLight = Color(0xFFA48BFF);
const _undoDark = Color(0xFF5236C9);

/// What an undo costs, as a small tag: "FREE" in green, or the coin price.
class UndoPrice extends StatelessWidget {
  const UndoPrice({super.key, required this.cost, this.size = 1});
  final int cost;
  final double size;

  @override
  Widget build(BuildContext context) {
    final free = cost == 0;
    return Container(
      padding: EdgeInsets.fromLTRB(free ? 6 * size : 3 * size, 1.5 * size, 6 * size, 1.5 * size),
      decoration: BoxDecoration(
        color: free ? Palette.success : Colors.white,
        borderRadius: BorderRadius.circular(9 * size),
        border: Border.all(color: free ? Colors.white : undoColor, width: 1.5 * size),
      ),
      child: free
          ? Text('FREE', style: PopType.of(10 * size, 1000, color: Colors.white, spacing: 0.4))
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CoinIcon(size: 13 * size),
                SizedBox(width: 2 * size),
                Text('$cost', style: PopType.of(11 * size, 1000, numbers: true)),
              ],
            ),
    );
  }
}

/// A chunky arrow that loops back round, drawn white with a soft shadow.
class RewindArrowPainter extends CustomPainter {
  const RewindArrowPainter({this.color = Colors.white});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final c = Offset(w * 0.55, size.height * 0.55);
    final r = w * 0.3;
    final stroke = w * 0.14;
    // An arc from the bottom left round over the top to the right side.
    final arc = Path()
      ..addArc(Rect.fromCircle(center: c, radius: r), math.pi * 0.85, math.pi * 1.45);
    // The arrowhead at the arc's start, pointing back (down and left).
    const startAngle = math.pi * 0.85;
    final tip = c + Offset(math.cos(startAngle), math.sin(startAngle)) * r;
    final head = Path()
      ..moveTo(tip.dx - w * 0.2, tip.dy - w * 0.17)
      ..lineTo(tip.dx + w * 0.1, tip.dy - w * 0.17)
      ..lineTo(tip.dx - w * 0.1, tip.dy + w * 0.13)
      ..close();
    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(0, w * 0.04);
    canvas.drawPath(arc, shadow);
    canvas.drawPath(head, Paint()..color = Colors.black.withValues(alpha: 0.18)..strokeJoin = StrokeJoin.round);
    canvas.restore();
    canvas.drawPath(
      arc,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      head,
      Paint()
        ..color = color
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = stroke * 0.4
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      head,
      Paint()
        ..color = color
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = stroke * 0.4
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(RewindArrowPainter old) => old.color != color;
}

/// "Undo move" on the end-of-round cards: a candy button with the looping
/// arrow, and its price (FREE or coins) as a small tag on its top-right
/// corner.
class UndoPill extends StatelessWidget {
  const UndoPill({
    super.key,
    required this.cost,
    required this.onPressed,
    this.colors = const [_undoLight, undoColor],
    this.base = _undoDark,
  });
  final int cost;
  final VoidCallback onPressed;
  final List<Color> colors;
  final Color base;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onPressed,
            child: Ink(
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: base, offset: const Offset(0, 4))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CustomPaint(size: Size.square(26), painter: RewindArrowPainter()),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Undo move', style: PopType.of(17, 1000, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(right: -4, top: -8, child: IgnorePointer(child: UndoPrice(cost: cost, size: 0.8))),
      ],
    );
  }
}
