import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../services/settings.dart';
import 'swatches.dart';
import 'type.dart';

/// Two lines to set how shiny and how light the balls are, each with a ball
/// sliding along it that shows the result, and the row of ball colours
/// above. A new player starts on Standard, the mark in the middle.
class LookLines extends StatefulWidget {
  const LookLines({super.key, required this.settings});
  final Settings settings;

  @override
  State<LookLines> createState() => _LookLinesState();
}

class _LookLinesState extends State<LookLines> {
  late double _shine = widget.settings.shine;
  late double _light = widget.settings.light;

  /// While sliding only these balls change; everything else follows when
  /// the ball is let go (the board's balls are drawn again then).
  void _preview({double? shine, double? light}) {
    double snap(double v) => (v - Palette.standardLook).abs() < 0.035 ? Palette.standardLook : v;
    setState(() {
      _shine = snap(shine ?? _shine);
      _light = snap(light ?? _light);
      Palette.setLook(shine: _shine, light: _light);
    });
  }

  void _keep() => widget.settings.setLook(shine: _shine, light: _light);

  @override
  Widget build(BuildContext context) {
    final standard = _shine == Palette.standardLook && _light == Palette.standardLook;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      decoration: BoxDecoration(color: Palette.well, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text('Ball colours', style: PopType.of(17, 800))),
              Semantics(
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    _preview(shine: Palette.standardLook, light: Palette.standardLook);
                    _keep();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text('Standard', style: PopType.of(13, 1000, color: standard ? Palette.inkSoft : Palette.accent)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [for (final c in Palette.balls) GlossyBall(color: c, size: 34)],
          ),
          const SizedBox(height: 6),
          _line('Shine', 'Matte', 'Shiny', _shine, 0, (v) => _preview(shine: v)),
          _line('Lightness', 'Deep', 'Light', _light, 3 % Palette.balls.length, (v) => _preview(light: v)),
        ],
      ),
    );
  }

  Widget _line(String name, String low, String high, double value, int ball, ValueChanged<double> onChanged) {
    final small = PopType.of(12, 900, color: Palette.inkSoft);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(low, style: small),
            Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(name, style: PopType.of(13, 1000)))),
            Text(high, style: small),
          ],
        ),
        SizedBox(
          height: 40,
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 10,
              trackShape: _MeasureTrack(),
              thumbShape: _BallThumb(Palette.balls[ball]),
              overlayShape: SliderComponentShape.noOverlay,
            ),
            child: Slider(
              value: value,
              semanticFormatterCallback: (v) => '$name ${(v * 100).round()}%',
              onChanged: onChanged,
              onChangeEnd: (_) => _keep(),
            ),
          ),
        ),
      ],
    );
  }
}

/// A rounded line with measuring marks; the standard one is taller.
class _MeasureTrack extends SliderTrackShape with BaseSliderTrackShape {
  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
  }) {
    final canvas = context.canvas;
    final rect = getPreferredRect(parentBox: parentBox, offset: offset, sliderTheme: sliderTheme);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.inflate(1), const Radius.circular(8)),
      Paint()
        ..shader = LinearGradient(colors: [Palette.pipEmpty, Palette.accent.withValues(alpha: 0.55)]).createShader(rect),
    );
    for (var i = 0; i <= 10; i++) {
      final x = rect.left + rect.width * i / 10;
      final tall = i == 5;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, rect.center.dy), width: tall ? 4 : 2, height: tall ? 22 : 8),
          const Radius.circular(2),
        ),
        Paint()..color = tall ? Palette.inkSoft : Colors.white.withValues(alpha: 0.8),
      );
    }
  }
}

/// The ball on the line, drawn with the shine and lightness chosen.
class _BallThumb extends SliderComponentShape {
  const _BallThumb(this.color);
  final Color color;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size.square(32);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(center + const Offset(0, 2), 17, Paint()..color = const Color(0x33203A6B));
    canvas.drawCircle(center, 17, Paint()..color = Colors.white);
    GlossyBall.paintBall(canvas, center, 14.5, color);
  }
}
