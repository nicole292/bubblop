import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'avatar_maker.dart' show AvatarLook;
import 'type.dart';

/// Pieces shared by the shop header and the end-of-round cards: a title
/// ribbon, golden rays behind the stars, a big outlined title and round
/// action buttons with a word under them.

/// The colours of an end-of-round card, taken from the player's Blop
/// (its skin colour), from light to dark. Very pale or very bright skins
/// are evened out so text and buttons stay easy to read.
class ResultTheme {
  const ResultTheme._(this.light, this.mid, this.deep, this.dark);

  factory ResultTheme.of(String avatar) {
    final base = HSLColor.fromColor(AvatarLook.parse(avatar).skin.color);
    final s = base.saturation.clamp(0.55, 0.9);
    Color at(double l) => base.withSaturation(s).withLightness(l).toColor();
    return ResultTheme._(at(0.7), at(0.58), at(0.46), at(0.33));
  }

  final Color light;
  final Color mid;
  final Color deep;
  final Color dark;

  /// A very soft tint, for icon backgrounds.
  Color get pale => Color.lerp(light, Colors.white, 0.72)!;

  RibbonColors get ribbon => RibbonColors(
    band: [light, mid, deep],
    tailTop: mid,
    tailBottom: deep,
    fold: dark,
    edge: deep,
    textShadow: dark,
  );
}

/// A chunky game button: a rounded rectangle with a darker edge underneath
/// that it presses down into, a glossy strip across the top and white
/// lettering. [filled] is the main action; otherwise it is white with
/// coloured lettering (the second action). [corner] sits on its top-right
/// corner (e.g. a price tag).
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.theme,
    this.icon,
    this.filled = true,
    this.height = 58,
    this.corner,
  });

  final String label;
  final VoidCallback onPressed;
  final ResultTheme theme;
  final IconData? icon;
  final bool filled;
  final double height;
  final Widget? corner;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final filled = widget.filled;
    final h = widget.height;
    final depth = filled ? 6.0 : 4.0;
    final radius = BorderRadius.circular(h * 0.32);
    final ink = filled ? Colors.white : t.deep;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) {
          setState(() => _down = false);
          widget.onPressed();
        },
        child: SizedBox(
          height: h + depth,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // The edge underneath.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: h,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: filled
                        ? t.dark
                        : Color.lerp(t.light, Colors.white, 0.35),
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                        color: t.dark.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 70),
                left: 0,
                right: 0,
                top: _down ? depth : 0,
                height: h,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: filled
                          ? [t.light, t.mid]
                          : [Colors.white, t.pale],
                    ),
                    border: Border.all(
                      color: filled
                          ? t.deep
                          : Color.lerp(t.light, Colors.white, 0.2)!,
                      width: 2,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // The glossy strip (main buttons only).
                      if (filled)
                        Positioned(
                          left: h * 0.22,
                          right: h * 0.22,
                          top: h * 0.08,
                          height: h * 0.3,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.26),
                              borderRadius: BorderRadius.circular(h),
                            ),
                          ),
                        ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.icon case final icon?) ...[
                                  Icon(
                                    icon,
                                    color: ink,
                                    size: h * 0.42,
                                    shadows: filled
                                        ? [
                                            Shadow(
                                              color: t.dark,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Text(
                                  widget.label,
                                  style: PopType.of(h * 0.36, 1000, color: ink)
                                      .copyWith(
                                        shadows: filled
                                            ? [
                                                Shadow(
                                                  color: t.dark,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ]
                                            : null,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.corner case final corner?)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 70),
                  right: -6,
                  top: (_down ? depth : 0) - 9,
                  child: IgnorePointer(child: corner),
                ),
            ],
          ),
        ),
      ),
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
              ),
              child: Icon(icon, color: theme.deep, size: 22),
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
        Paint()..color = const Color(0x333A2D9E),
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
      Paint()..color = const Color(0x443A2D9E),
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
