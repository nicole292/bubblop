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

class _LuckySpinState extends State<_LuckySpin> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600));
  double _endAngle = 0;
  String? _won;
  bool _spinning = false;

  static const _colors = [
    Color(0xFFFF5C8A),
    Color(0xFFFFB020),
    Color(0xFF7ED957),
    Color(0xFF3FA9F5),
    Color(0xFFB04CFF),
    Color(0xFFFF8A1A),
    Color(0xFF2EC9A0),
    Color(0xFF7B5CFF),
  ];

  @override
  void dispose() {
    _turn.dispose();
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
      _endAngle = math.pi * 2 * 5 - (slot + 0.5) * math.pi * 2 / n;
    });
    await _turn.forward();
    if (!mounted) return;
    widget.onWin?.call();
    setState(() => _won = given);
  }

  static String _days(int n) => n == 1 ? '1 day' : '$n days';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        width: 330,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('LUCKY SPIN', style: PopType.panelTitle),
            Text('One free spin every week', style: PopType.of(13, 800, color: Palette.inkSoft)),
            const SizedBox(height: 12),
            SizedBox.square(
              dimension: 260,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _turn,
                    builder: (context, _) => Transform.rotate(
                      angle: _endAngle * Curves.easeOutCubic.transform(_turn.value),
                      child: CustomPaint(size: const Size.square(250), painter: _WheelPainter(_colors)),
                    ),
                  ),
                  // The hub.
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: Palette.gold, width: 4),
                      boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6)],
                    ),
                    child: Icon(Icons.star_rounded, color: Palette.gold, size: 26),
                  ),
                  // The pointer at the top.
                  Positioned(
                    top: -2,
                    child: CustomPaint(size: const Size(30, 34), painter: _PointerPainter()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (!_spinning && !widget.progress.canSpin(DateTime.now())) ...[
              Text('Come back in ${_days(widget.progress.daysToNextSpin(DateTime.now()))}!',
                  textAlign: TextAlign.center, style: PopType.of(20, 1000, color: Palette.accent)),
              const SizedBox(height: 14),
              SoftButton(label: 'OK', onPressed: () => Navigator.pop(context)),
            ] else if (_won case final won?) ...[
              Text('You won', style: PopType.of(14, 900, color: Palette.inkSoft)),
              Text(won, textAlign: TextAlign.center, style: PopType.of(24, 1000, color: Palette.accent)),
              const SizedBox(height: 14),
              BigButton(label: 'Collect', icon: Icons.check_rounded, onPressed: () => Navigator.pop(context)),
            ] else
              BigButton(
                label: _spinning ? 'Spinning…' : 'Spin!',
                icon: Icons.refresh_rounded,
                onPressed: () {
                  if (!_spinning) _spin();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.colors);
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final n = SpinPrize.wheel.length;
    final sweep = math.pi * 2 / n;
    // Slot 0 starts at the top and the slots go clockwise.
    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + i * sweep;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), start, sweep, true, Paint()..color = colors[i % colors.length]);
      canvas.drawLine(
        c,
        c + Offset(math.cos(start), math.sin(start)) * r,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2,
      );
      // The prize's name along the slice.
      final mid = start + sweep / 2;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(mid);
      final tp = TextPainter(
        text: TextSpan(text: SpinPrize.wheel[i].label, style: PopType.of(12, 1000, color: Colors.white)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: r * 0.62);
      tp.paint(canvas, Offset(r * 0.3, -tp.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_WheelPainter old) => false;
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF26285A));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_PointerPainter old) => false;
}
