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

/// The undo button in the power-up bar: a glossy purple key that presses
/// down, with a looping arrow that whirls backwards when tapped and the
/// price on a little tag under it. Dim when there is nothing to undo.
class UndoBadgeButton extends StatefulWidget {
  const UndoBadgeButton({super.key, required this.cost, required this.onPressed});

  /// Null when there is nothing to undo.
  final int? cost;
  final VoidCallback onPressed;

  @override
  State<UndoBadgeButton> createState() => _UndoBadgeButtonState();
}

class _UndoBadgeButtonState extends State<UndoBadgeButton> with SingleTickerProviderStateMixin {
  /// A quick backwards whirl when tapped.
  late final _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
  bool _down = false;

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cost = widget.cost;
    final enabled = cost != null;
    const depth = 4.0;
    final pressed = _down && enabled;
    return Tooltip(
      message: !enabled
          ? 'Nothing to undo yet'
          : cost == 0
              ? 'Undo your last move (free this round)'
              : 'Undo your last move for $cost coins',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          if (enabled) _spin.forward(from: 0);
          widget.onPressed();
        },
        child: Center(
          child: SizedBox(
            width: 54,
            height: 56,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Opacity(
                  opacity: enabled ? 1 : 0.45,
                  child: SizedBox(
                    width: 48,
                    height: 46 + depth,
                    child: Stack(
                      children: [
                        // The key's darker underside.
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 46,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: _undoDark,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [BoxShadow(color: undoColor.withValues(alpha: 0.4), blurRadius: 8, offset: const Offset(0, 3))],
                            ),
                          ),
                        ),
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 70),
                          left: 0,
                          right: 0,
                          top: pressed ? depth : 0,
                          height: 46,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [_undoLight, undoColor],
                              ),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2),
                            ),
                            child: Stack(
                              children: [
                                // A glossy shine across the top.
                                Positioned(
                                  left: 6,
                                  right: 6,
                                  top: 3,
                                  height: 12,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.3),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                                Center(
                                  child: AnimatedBuilder(
                                    animation: _spin,
                                    builder: (context, child) => Transform.rotate(
                                      angle: -Curves.easeOutBack.transform(_spin.value) * 6.283,
                                      child: child,
                                    ),
                                    child: const CustomPaint(size: Size.square(32), painter: RewindArrowPainter()),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (enabled) Positioned(bottom: -4, child: UndoPrice(cost: cost, size: 0.9)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Undo move" on the lost-round cards, with its price: a purple
/// candy button with the looping arrow.
class UndoPill extends StatelessWidget {
  const UndoPill({super.key, required this.cost, required this.onPressed});
  final int cost;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onPressed,
        child: Ink(
          height: 52,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_undoLight, undoColor],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2),
            boxShadow: const [BoxShadow(color: _undoDark, offset: Offset(0, 4))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CustomPaint(size: Size.square(28), painter: RewindArrowPainter()),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Undo move', style: PopType.of(17, 1000, color: Colors.white)),
                ),
              ),
              const SizedBox(width: 8),
              UndoPrice(cost: cost, size: 1.15),
            ],
          ),
        ),
      ),
    );
  }
}
