import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../progress/cosmetics.dart';
import '../services/settings.dart';
import 'swatches.dart';
import 'type.dart';

/// One line from Shiny (strong, pure colours) to Light (paler ones) for the
/// ball colours, with a blue ball sliding
/// along it that shows the result. A new player starts on standard, the tall
/// mark in the middle. In Settings, the pause menu and Shapes.
class LightLine extends StatefulWidget {
  const LightLine({super.key, required this.settings, this.words = true});
  final Settings settings;

  /// "Shiny" and "Light" at the ends; without them the line is longer.
  final bool words;

  @override
  State<LightLine> createState() => _LightLineState();
}

class _LightLineState extends State<LightLine> {
  /// Where the ball is while it is being slid, else null. Everything else
  /// follows when it is let go (the board's balls are drawn again then).
  double? _sliding;

  void _slide(double v) {
    // The middle holds on a little, so standard is easy to find again.
    final light = (v - Palette.standardLight).abs() < 0.04 ? Palette.standardLight : v;
    Palette.setLight(light);
    setState(() => _sliding = light);
  }

  void _letGo() {
    final light = _sliding;
    if (light == null) return;
    _sliding = null;
    widget.settings.light = light;
  }

  @override
  Widget build(BuildContext context) {
    final style = PopType.of(14, 900, color: Palette.inkSoft);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.words ? 8 : 0, vertical: 4),
      child: Row(
        children: [
          if (widget.words) Text('Shiny', style: style),
          Expanded(
            child: SizedBox(
              height: 44,
              child: SliderTheme(
                data: SliderThemeData(
                  trackHeight: 10,
                  trackShape: _MeasureTrack(),
                  thumbShape: _BallThumb(Palette.tone(Cosmetics.classic.colors[3])),
                  overlayShape: SliderComponentShape.noOverlay,
                ),
                child: Slider(
                  value: _sliding ?? widget.settings.light,
                  semanticFormatterCallback: (v) => 'Ball colours ${(v * 100).round()}% light',
                  onChanged: _slide,
                  onChangeEnd: (_) => _letGo(),
                ),
              ),
            ),
          ),
          if (widget.words) Text('Light', style: style),
        ],
      ),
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
        ..shader = const LinearGradient(colors: [Color(0xFF0070E0), Color(0xFF1E90FF), Color(0xFF8CC6FF)]).createShader(rect),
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

/// The ball on the line, drawn in the colour chosen.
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
