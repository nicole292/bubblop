import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import 'buttons.dart';
import 'type.dart';
import 'undo_button.dart' show UndoPrice;

/// Pieces shared by the shop header and the end-of-round cards: a title
/// ribbon, golden rays behind the stars, a big outlined title and round
/// action buttons with a word under them.

/// The colours of an end-of-round card: the navy of the game's text for
/// the ribbon, titles and bars, and calm greys for everything small, so
/// only the orange-pink main button and the gold stars and coins pop.
class ResultTheme {
  const ResultTheme._(this.light, this.mid, this.deep, this.dark);

  static const game = ResultTheme._(
    Color(0xFF5A5E9E),
    Color(0xFF26285A),
    Color(0xFF26285A),
    Color(0xFF26285A),
  );

  final Color light;
  final Color mid;
  final Color deep;
  final Color dark;

  /// A soft tint, for icon backgrounds and the light button.
  Color get pale => Palette.well;

  /// Small print (REWARDS, "Your best score").
  Color get soft => Palette.inkSoft;

  /// The empty part of a bar, and its rim.
  Color get track => Palette.well;
  Color get trackEdge => Palette.pipEmpty;

  /// A soft shadow under the big titles.
  Color get titleShadow => const Color(0x26000000);

  /// The main button (Play again, Next level, Try again): the game's
  /// usual orange-pink.
  Widget button({required String label, required IconData icon, required VoidCallback onPressed}) => BigButton(
    label: label,
    icon: icon,
    onPressed: onPressed,
    festive: false,
  );

  /// The title ribbon: one even navy, tails included (only the tuck
  /// under each end is darker, so it still reads as folded).
  RibbonColors get ribbon => const RibbonColors(
    band: [Color(0xFF34377A), Color(0xFF34377A)],
    tailTop: Color(0xFF34377A),
    tailBottom: Color(0xFF34377A),
    fold: Color(0xFF15163A),
    edge: Color(0xFF34377A),
    textShadow: Color(0xFF15163A),
  );
}

/// "Undo move" on the end-of-round cards, in the big buttons' style but
/// light (it is the second action), with its price as a small tag on the
/// top-right corner.
class UndoMoveButton extends StatelessWidget {
  const UndoMoveButton({
    super.key,
    required this.cost,
    required this.onPressed,
    required this.theme,
  });
  final int cost;
  final VoidCallback onPressed;
  final ResultTheme theme;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        BigButton(
          label: 'Undo move',
          icon: Icons.undo_rounded,
          height: 48,
          colors: [Colors.white, theme.pale],
          baseColor: theme.trackEdge,
          textColor: theme.dark,
          festive: false,
          onPressed: onPressed,
        ),
        Positioned(
          right: -4,
          top: -6,
          child: IgnorePointer(child: UndoPrice(cost: cost, size: 0.8)),
        ),
      ],
    );
  }
}

/// The colours of a [RibbonPainter].
class RibbonColors {
  const RibbonColors({
    required this.band,
    required this.tailTop,
    required this.tailBottom,
    required this.fold,
    required this.edge,
    required this.textShadow,
  });

  final List<Color> band;
  final Color tailTop;
  final Color tailBottom;
  final Color fold;
  final Color edge;
  final Color textShadow;

  /// Orange into pink: the shop and a won level.
  static const pink = RibbonColors(
    band: [Color(0xFFFFB347), Color(0xFFFF7C6E), Color(0xFFFF5C8A)],
    tailTop: Color(0xFFFF7C93),
    tailBottom: Color(0xFFD9466F),
    fold: Color(0xFF9E2A55),
    edge: Color(0xFFE8407A),
    textShadow: Color(0xFFB8336A),
  );

  /// The game's purple: a lost level or a finished Classic round.
  static const purple = RibbonColors(
    band: [Color(0xFFA48BFF), Color(0xFF8E6BFF), Color(0xFF7352EC)],
    tailTop: Color(0xFF8C72F5),
    tailBottom: Color(0xFF5E43D6),
    fold: Color(0xFF3A2896),
    edge: Color(0xFF5E43D6),
    textShadow: Color(0xFF4A33B8),
  );

  /// Sky blue: the end-of-round cards.
  static const blue = RibbonColors(
    band: [Color(0xFF8AD6FA), Color(0xFF4FB2F2), Color(0xFF2F95E8)],
    tailTop: Color(0xFF55AEEB),
    tailBottom: Color(0xFF2479C9),
    fold: Color(0xFF15518F),
    edge: Color(0xFF2479C9),
    textShadow: Color(0xFF1A63AA),
  );

  /// Red: a lost level or a finished Classic round.
  static const red = RibbonColors(
    band: [Color(0xFFFF7A7A), Color(0xFFF04A55), Color(0xFFD62F45)],
    tailTop: Color(0xFFE8505C),
    tailBottom: Color(0xFFB8243A),
    fold: Color(0xFF7E1426),
    edge: Color(0xFFB8243A),
    textShadow: Color(0xFF9E1C30),
  );

  /// Gold: a new best.
  static const gold = RibbonColors(
    band: [Color(0xFFFFE07A), Color(0xFFFFC233), Color(0xFFF2A100)],
    tailTop: Color(0xFFFFC94A),
    tailBottom: Color(0xFFE09000),
    fold: Color(0xFF9A5E00),
    edge: Color(0xFFD98C00),
    textShadow: Color(0xFFB06F00),
  );
}

/// A title on a ribbon, e.g. LEVEL 12.
class TitleRibbon extends StatelessWidget {
  const TitleRibbon({
    super.key,
    required this.text,
    this.colors = RibbonColors.pink,
    this.width = 200,
    this.fontSize = 20,
  });
  final String text;
  final RibbonColors colors;
  final double width;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width * 0.3,
      child: CustomPaint(
        painter: RibbonPainter(colors: colors),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: width * 0.012,
            left: width * 0.2,
            right: width * 0.2,
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                style:
                    PopType.of(
                      fontSize,
                      1000,
                      color: Colors.white,
                      spacing: 1.6,
                    ).copyWith(
                      height: 1,
                      shadows: [
                        Shadow(
                          color: colors.textShadow,
                          offset: const Offset(0, 2.5),
                        ),
                      ],
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft golden rays turning slowly behind [child] (the stars of a win).
class SunRays extends StatefulWidget {
  const SunRays({
    super.key,
    required this.child,
    this.size = 220,
    this.color = const Color(0xFFFFC233),
  });
  final Widget child;
  final double size;
  final Color color;

  @override
  State<SunRays> createState() => _SunRaysState();
}

class _SunRaysState extends State<SunRays> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        // The rays spill out around the child without taking up room.
        Positioned.fill(
          child: IgnorePointer(
            child: OverflowBox(
              maxWidth: widget.size,
              maxHeight: widget.size,
              child: AnimatedBuilder(
                animation: _turn,
                builder: (context, _) => CustomPaint(
                  size: Size.square(widget.size),
                  painter: _RaysPainter(turn: _turn.value, color: widget.color),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _RaysPainter extends CustomPainter {
  _RaysPainter({required this.turn, required this.color});
  final double turn;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final rect = Rect.fromCircle(center: c, radius: r);
    // A glow in the middle, fading out.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)],
        ).createShader(rect),
    );
    // Twelve rays, fading towards their ends.
    final rays = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0)],
        stops: const [0.15, 1],
      ).createShader(rect);
    const n = 12;
    for (var i = 0; i < n; i++) {
      final a = turn * 2 * math.pi + i * 2 * math.pi / n;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a - 0.11) * r, c.dy + math.sin(a - 0.11) * r)
        ..lineTo(c.dx + math.cos(a + 0.11) * r, c.dy + math.sin(a + 0.11) * r)
        ..close();
      canvas.drawPath(path, rays);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) =>
      old.turn != turn || old.color != color;
}

/// A big cheerful title: a colour gradient, a thick white outline and a
/// soft drop shadow, like the titles in most casual games.
class OutlinedTitle extends StatelessWidget {
  const OutlinedTitle({
    super.key,
    required this.text,
    required this.colors,
    this.size = 38,
    this.shadow = const Color(0x33000000),
    this.outline = true,
  });
  final String text;
  final bool outline;
  final List<Color> colors;
  final double size;
  final Color shadow;

  @override
  Widget build(BuildContext context) {
    final base = PopType.of(size, 1000).copyWith(height: 1.05);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Stack(
        children: [
          Text(
            text,
            style: base.copyWith(
              foreground: Paint()
                ..color = outline ? Colors.white : Colors.transparent
                ..style = PaintingStyle.stroke
                ..strokeWidth = size * 0.2
                ..strokeJoin = StrokeJoin.round,
              color: null,
              shadows: [
                Shadow(
                  color: shadow,
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
          ),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: colors,
            ).createShader(rect),
            child: Text(text, style: base.copyWith(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

/// A small round icon button for a card's top corner (Home, Levels,
/// Replay on the end-of-round cards).
class CornerAction extends StatelessWidget {
  const CornerAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    required this.theme,
  });
  final ResultTheme theme;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: theme.pale,
                shape: BoxShape.circle,
                border: Border.all(color: theme.trackEdge, width: 1.5),
              ),
              child: Icon(icon, color: theme.dark, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}

/// A title ribbon: an orange-pink band, slightly arched, with folded tails
/// tucked behind each end, a gloss and stitching.
class RibbonPainter extends CustomPainter {
  const RibbonPainter({this.colors = RibbonColors.pink});
  final RibbonColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const arch = 3.5;
    final tail = w * 0.16;
    final bandH = h * 0.72;
    final x0 = tail * 0.72;
    final x1 = w - x0;
    final top = arch;
    final bot = top + bandH;

    // The tails: lower than the band, notched at the far end.
    final tailTop = top + h * 0.2;
    final tailBot = tailTop + bandH * 0.86;
    final tailPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [colors.tailTop, colors.tailBottom],
      ).createShader(Rect.fromLTWH(0, tailTop, w, tailBot - tailTop));
    for (final left in [true, false]) {
      final o = left ? 0.0 : w;
      final d = left ? 1.0 : -1.0;
      final p = Path()
        ..moveTo(o + d * (x0 + tail * 0.5), tailTop)
        ..lineTo(o, tailTop)
        ..lineTo(o + d * tail * 0.34, (tailTop + tailBot) / 2)
        ..lineTo(o, tailBot)
        ..lineTo(o + d * (x0 + tail * 0.5), tailBot)
        ..close();
      canvas.drawPath(
        p.shift(const Offset(0, 3)),
        Paint()..color = colors.fold.withValues(alpha: 0.22),
      );
      canvas.drawPath(p, tailPaint);
      // The fold where the tail tucks under the band.
      canvas.drawPath(
        Path()
          ..moveTo(o + d * x0, bot - arch * 0.2)
          ..lineTo(o + d * (x0 + tail * 0.5), tailBot)
          ..lineTo(o + d * x0, tailBot)
          ..close(),
        Paint()..color = colors.fold,
      );
    }

    // The band, its top and bottom edges arching up a little.
    final band = Path()
      ..moveTo(x0, top + arch)
      ..quadraticBezierTo(w / 2, top - arch, x1, top + arch)
      ..lineTo(x1, bot + arch)
      ..quadraticBezierTo(w / 2, bot - arch, x0, bot + arch)
      ..close();
    canvas.drawPath(
      band.shift(const Offset(0, 3)),
      Paint()..color = colors.fold.withValues(alpha: 0.3),
    );
    canvas.drawPath(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors.band,
        ).createShader(Rect.fromLTRB(x0, top, x1, bot + arch)),
    );
    canvas.save();
    canvas.clipPath(band);
    canvas.drawRect(
      Rect.fromLTRB(x0, top - arch, x1, top + bandH * 0.42),
      Paint()..color = Colors.white.withValues(alpha: 0.2),
    );
    canvas.restore();
    // Stitching just inside the top and bottom edges.
    final stitch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.55);
    for (final (y, bend) in [
      (top + arch + 4, -arch),
      (bot + arch - 4, -arch),
    ]) {
      const n = 22;
      for (var i = 0; i < n; i += 2) {
        double px(int k) => x0 + 7 + (x1 - x0 - 14) * k / n;
        double py(int k) {
          final t = k / n;
          return y + bend * 2 * (1 - (2 * t - 1) * (2 * t - 1)) / 2;
        }

        canvas.drawLine(
          Offset(px(i), py(i)),
          Offset(px(i + 1), py(i + 1)),
          stitch,
        );
      }
    }
    canvas.drawPath(
      band,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = colors.edge,
    );
  }

  @override
  bool shouldRepaint(RibbonPainter old) => old.colors != colors;
}
