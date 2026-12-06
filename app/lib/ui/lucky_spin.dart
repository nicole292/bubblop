import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../progress/daily.dart';
import '../progress/progress.dart';
import 'buttons.dart';
import 'type.dart';

/// Three stars for a won level that pop in one by one: gold for the ones
/// earned, pale for the rest.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 44});
  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 1 ? 0 : size * 0.2),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 500 + i * 250),
              curve: Interval(i / 3 * 0.6, 1, curve: Curves.elasticOut),
              builder: (context, t, child) => Transform.scale(scale: t, child: child),
              child: Icon(
                Icons.star_rounded,
                size: i == 1 ? size * 1.2 : size,
                color: i < stars ? Palette.gold : Palette.pipEmpty,
                shadows: i < stars ? [Shadow(color: Palette.gold.withValues(alpha: 0.5), blurRadius: 10)] : null,
              ),
            ),
          ),
      ],
    );
  }
}

/// The weekly lucky wheel: eight prizes, a pointer at the top. Spinning
/// lands on one (chosen and given by [Progress.spin]) and shows what was won.
Future<void> showLuckySpin(
  BuildContext context, {
  required Progress progress,
  VoidCallback? onWin,
}) =>
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Palette.scrim.withValues(alpha: 0.5),
      builder: (context) => _LuckySpin(progress: progress, onWin: onWin),
    );

class _LuckySpin extends StatefulWidget {
  const _LuckySpin({required this.progress, this.onWin});
  final Progress progress;
  final VoidCallback? onWin;

  @override
  State<_LuckySpin> createState() => _LuckySpinState();
}

class _LuckySpinState extends State<_LuckySpin> with TickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
  // Always running: blinks the bulbs and drifts the confetti.
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();
  double _endAngle = 0;
  String? _won;
  bool _spinning = false;

  @override
  void dispose() {
    _turn.dispose();
    _clock.dispose();
    super.dispose();
  }

  Future<void> _spin() async {
    if (_spinning) return;
    final result = widget.progress.spin(DateTime.now(), math.Random());
    if (result == null) {
      Navigator.pop(context);
      return;
    }
    final (slot, given) = result;
    final n = SpinPrize.wheel.length;
    // Several full turns, then stop with the slot's middle under the pointer.
    setState(() {
      _spinning = true;
      _endAngle = math.pi * 2 * 6 - (slot + 0.5) * math.pi * 2 / n;
    });
    await _turn.forward();
    if (!mounted) return;
    widget.onWin?.call();
    setState(() => _won = given);
  }

  static String _days(int n) => n == 1 ? '1 day' : '$n days';

  @override
  Widget build(BuildContext context) {
    final ready = widget.progress.canSpin(DateTime.now());
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: 340,
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF8E6BFF), Color(0xFF5B3FD9)],
              ),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 3),
              boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('LUCKY SPIN', style: PopType.of(28, 1000, color: Colors.white)),
                Text('One free spin every week', style: PopType.of(13, 800, color: Colors.white.withValues(alpha: 0.85))),
                const SizedBox(height: 12),
                SizedBox.square(
                  dimension: 280,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_turn, _clock]),
                    builder: (context, _) {
                      final t = _clock.value * 60;
                      final turn = Curves.easeOutQuart.transform(_turn.value);
                      return Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          // A soft glow behind the wheel.
                          Container(
                            width: 270,
                            height: 270,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFFD45C).withValues(alpha: 0.35 + 0.15 * math.sin(t * 3)),
                                  blurRadius: 28,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                          ),
                          Transform.rotate(
                            angle: _endAngle * turn,
                            child: const CustomPaint(size: Size.square(232), painter: WheelPainter()),
                          ),
                          // The gold rim with bulbs stays still while the wheel turns.
                          CustomPaint(
                            size: const Size.square(272),
                            painter: _RimPainter(lights: _spinning && _won == null ? t * 4 : t, won: _won != null),
                          ),
                          // The hub.
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const RadialGradient(
                                center: Alignment(-0.3, -0.4),
                                colors: [Color(0xFFFFF3B8), Color(0xFFF2A900)],
                              ),
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 2))],
                            ),
                            child: const Icon(Icons.star_rounded, color: Colors.white, size: 28),
                          ),
                          // The pointer at the top: it wiggles as slices tick past.
                          Positioned(
                            top: -6,
                            child: Transform.rotate(
                              angle: _spinning && _won == null ? math.sin(_endAngle * turn * SpinPrize.wheel.length) * 0.25 * (1 - turn) : 0,
                              alignment: Alignment.topCenter,
                              child: CustomPaint(size: const Size(34, 40), painter: PointerPainter()),
                            ),
                          ),
                          if (_won != null) Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _ConfettiPainter(t)))),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                if (!_spinning && !ready) ...[
                  Text('Come back in ${_days(widget.progress.daysToNextSpin(DateTime.now()))}!',
                      textAlign: TextAlign.center, style: PopType.of(21, 1000, color: Colors.white)),
                  const SizedBox(height: 14),
                  BigButton(label: 'OK', onPressed: () => Navigator.pop(context)),
                ] else if (_won case final won?) ...[
                  Text('YOU WON', style: PopType.of(15, 1000, color: const Color(0xFFFFE27A))),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.3, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (context, k, child) => Transform.scale(scale: k, child: child),
                    child: Text(won, textAlign: TextAlign.center, style: PopType.of(28, 1000, color: Colors.white)),
                  ),
                  const SizedBox(height: 14),
                  BigButton(label: 'Collect', icon: Icons.check_rounded, onPressed: () => Navigator.pop(context)),
                ] else
                  BigButton(
                    label: _spinning ? 'Good luck…' : 'SPIN!',
                    icon: Icons.refresh_rounded,
                    onPressed: () {
                      if (!_spinning) _spin();
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Slice colours, the same on the home screen's little wheel.
const _sliceColors = [
  Color(0xFFFF5C8A),
  Color(0xFFFFB020),
  Color(0xFF7ED957),
  Color(0xFF3FA9F5),
  Color(0xFFB04CFF),
  Color(0xFFFF8A1A),
  Color(0xFF2EC9A0),
  Color(0xFF7B5CFF),
];

/// The prize wheel. Slot 0 starts at the top and the slots go clockwise.
/// [small] draws the home screen's tiny version: no words, a gold rim with
/// a few bulbs blinking to [lights].
class WheelPainter extends CustomPainter {
  const WheelPainter({this.small = false, this.lights = 0});
  final bool small;
  final double lights;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final r = small ? outer * 0.8 : outer;
    final n = SpinPrize.wheel.length;
    final sweep = math.pi * 2 / n;
    final rect = Rect.fromCircle(center: c, radius: r);
    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + i * sweep;
      final base = _sliceColors[i % _sliceColors.length];
      // Lighter towards the middle, so each slice looks a bit round.
      canvas.drawArc(
        rect,
        start,
        sweep,
        true,
        Paint()
          ..shader = RadialGradient(
            colors: [Color.lerp(base, Colors.white, 0.45)!, base, Color.lerp(base, Colors.black, 0.12)!],
            stops: const [0, 0.7, 1],
          ).createShader(rect),
      );
      canvas.drawLine(
        c,
        c + Offset(math.cos(start), math.sin(start)) * r,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..strokeWidth = small ? 1.2 : 2.5,
      );
      if (small) continue;
      // The prize's name along the slice.
      final mid = start + sweep / 2;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(mid);
      final tp = TextPainter(
        text: TextSpan(
          text: SpinPrize.wheel[i].label,
          style: PopType.of(12, 1000, color: Colors.white).copyWith(
            shadows: const [Shadow(color: Color(0x66000000), blurRadius: 2, offset: Offset(0, 1))],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: r * 0.6);
      tp.paint(canvas, Offset(r * 0.32, -tp.height / 2));
      canvas.restore();
    }
    if (small) {
      final rim = Rect.fromCircle(center: c, radius: outer * 0.9);
      canvas.drawCircle(
        c,
        outer * 0.9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = outer * 0.2
          ..shader = const SweepGradient(
            colors: [Color(0xFFFFE27A), Color(0xFFF2A900), Color(0xFFFFF3B8), Color(0xFFE09A00), Color(0xFFFFE27A)],
          ).createShader(rim),
      );
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        final on = (i + (lights * 3).floor()).isEven;
        canvas.drawCircle(
          c + Offset(math.cos(a), math.sin(a)) * outer * 0.9,
          outer * 0.055,
          Paint()..color = on ? Colors.white : const Color(0xFFFFF3B8).withValues(alpha: 0.6),
        );
      }
      canvas.drawCircle(c, outer * 0.16, Paint()..color = Colors.white);
      canvas.drawCircle(c, outer * 0.1, Paint()..color = const Color(0xFFF2A900));
    }
  }

  @override
  bool shouldRepaint(WheelPainter old) => old.lights != lights || old.small != small;
}

/// The big wheel's gold rim with sixteen bulbs that chase round.
class _RimPainter extends CustomPainter {
  _RimPainter({required this.lights, required this.won});
  final double lights;
  final bool won;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 10;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20
        ..shader = const SweepGradient(
          colors: [Color(0xFFFFE27A), Color(0xFFF2A900), Color(0xFFFFF3B8), Color(0xFFE09A00), Color(0xFFFFE27A)],
        ).createShader(rect),
    );
    canvas.drawCircle(
      c,
      r - 10,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFB87800),
    );
    const n = 16;
    final step = (lights * 2).floor();
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + i * math.pi * 2 / n;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      // Chasing lights: every third bulb is on and the pattern moves round.
      // After a win they all flash together.
      final on = won ? step.isEven : (i + step) % 3 == 0;
      if (on) {
        canvas.drawCircle(p, 7, Paint()..color = Colors.white.withValues(alpha: 0.45)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      }
      canvas.drawCircle(p, 4.5, Paint()..color = on ? Colors.white : const Color(0xFFFFF3B8).withValues(alpha: 0.55));
    }
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.lights != lights || old.won != won;
}

/// A pink pointer with a gold edge, pointing down at the wheel.
class PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w / 2, h)
      ..quadraticBezierTo(w * 0.1, h * 0.5, w * 0.1, h * 0.32)
      ..arcToPoint(Offset(w * 0.9, h * 0.32), radius: Radius.circular(w * 0.4))
      ..quadraticBezierTo(w * 0.9, h * 0.5, w / 2, h)
      ..close();
    canvas.drawShadow(path, Colors.black, 3, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFA62B), Color(0xFFFF5C8A)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.08
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );
    canvas.drawCircle(Offset(w / 2, h * 0.32), w * 0.12, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(PointerPainter old) => false;
}

/// Confetti raining over the wheel after a win.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    for (var i = 0; i < 40; i++) {
      final x0 = rnd.nextDouble() * size.width;
      final speed = 60 + rnd.nextDouble() * 80;
      final phase = rnd.nextDouble() * 10;
      final y = ((t + phase) * speed) % (size.height + 40) - 20;
      final x = x0 + math.sin((t + phase) * 3) * 12;
      final paint = Paint()..color = _sliceColors[i % _sliceColors.length];
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((t + phase) * 5);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -2.5, 8, 5), const Radius.circular(1.5)), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => true;
}
