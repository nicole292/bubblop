import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pop_core/pop_core.dart';

import '../game/palette.dart';
import '../progress/progress.dart';
import '../progress/rewards.dart';
import 'buttons.dart';
import 'glass.dart';
import 'goal_icon.dart';
import 'avatar.dart';
import 'lucky_spin.dart' show StarRow;
import 'type.dart';

/// The level map: one road of levels winding up the screen, level 1 at the
/// bottom. Finished levels are candy balls with their stars, the next one
/// is white and glows with your picture above it, locked ones are frosted
/// glass. Gift badges mark the levels with gifts. Tapping a level opens its
/// goal card.
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({
    super.key,
    required this.progress,
    required this.onBack,
    required this.onPlay,
    required this.onAwards,
    required this.onTap,
    required this.onDeny,
    this.openLevel,
    this.avatar = 'ball',
  });

  /// Your picture, shown above the level you're on.
  final String avatar;

  final Progress progress;
  final VoidCallback onBack;

  final ValueChanged<LevelDef> onPlay;

  /// Opens the awards (achievements).
  final VoidCallback onAwards;
  final VoidCallback onTap;
  final VoidCallback onDeny;

  /// A level whose goal card opens straight away (after "Next level").
  final int? openLevel;

  @override
  State<LevelSelectScreen> createState() => LevelSelectScreenState();
}

class LevelSelectScreenState extends State<LevelSelectScreen>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();
  final _scroll = ScrollController();
  late int? _open = widget.openLevel;

  /// Sizes of the path map, set while laying it out.
  _PathMetrics? _metrics;

  @override
  void initState() {
    super.initState();
    // Start with the next level to play in view, a little above the middle.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final m = _metrics;
      if (m == null || !_scroll.hasClients) return;
      final target =
          m.offsetOf(widget.progress.currentLevel) -
          _scroll.position.viewportDimension * 0.4;
      _scroll.jumpTo(target.clamp(0.0, _scroll.position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Back while a goal card is open closes the card. Returns false when
  /// there was none (then back leaves the map).
  bool closeIntro() {
    if (_open == null) return false;
    widget.onTap();
    setState(() => _open = null);
    return true;
  }

  void _tapLevel(int level) {
    if (!widget.progress.isUnlocked(level)) {
      widget.onDeny();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Complete level ${widget.progress.unlockedLevel} to unlock the next one!',
              style: PopType.of(15, 800, color: Colors.white),
            ),
            backgroundColor: Palette.ink,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      return;
    }
    widget.onTap();
    setState(() => _open = level);
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.progress;
    return SkyGradient(
      child: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Row(
                    children: [
                      GlassBackButton(onPressed: widget.onBack),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              'Levels',
                              style: PopType.of(26, 1000, color: Colors.white),
                            ),
                            // One line that shrinks to fit, stars included.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${progress.completedCount} of ${Campaign.count} complete  ·  ★ ${progress.totalStars}',
                                maxLines: 1,
                                style: PopType.of(
                                  13,
                                  800,
                                  color: const Color(0xD9FFFFFF),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      GlassIconButton(
                        icon: Icons.emoji_events_rounded,
                        tooltip: 'Awards',
                        onPressed: widget.onAwards,
                      ),
                      const SizedBox(width: 8),
                      CoinChip(coins: progress.coins),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // Nearly full width on a tablet, a little short of the edges.
                      final width = math.min(constraints.maxWidth, 455.0);
                      // One level at a time along a winding path.
                      final node = (width * 0.19).clamp(60.0, 84.0);
                      final m = _metrics = _PathMetrics(
                        width: width - 32,
                        node: node,
                      );
                      return Stack(
                        children: [
                          // Soft clouds drifting by on both sides.
                          Positioned.fill(child: IgnorePointer(child: _Clouds(scroll: _scroll))),
                          ListView.builder(
                            controller: _scroll,
                            // Level 1 at the bottom: the road climbs up.
                            reverse: true,
                            padding: EdgeInsets.fromLTRB(
                              (constraints.maxWidth - m.width) / 2,
                              28,
                              (constraints.maxWidth - m.width) / 2,
                              24,
                            ),
                            itemCount: Campaign.count,
                            // Every row has the same height, so a long map scrolls smoothly.
                            itemExtent: m.rowHeight,
                            itemBuilder: (context, i) => _PathRow(
                              level: i + 1,
                              metrics: m,
                              progress: progress,
                              pulse: _pulse,
                              avatar: widget.avatar,
                              onTap: () => _tapLevel(i + 1),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          if (_open != null)
            LevelIntro(
              level: Campaign.level(_open!),
              progress: progress,
              onPlay: () => widget.onPlay(Campaign.level(_open!)),
              onClose: () {
                widget.onTap();
                setState(() => _open = null);
              },
            ),
        ],
      ),
    );
  }
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.level,
    required this.size,
    required this.progress,
    required this.pulse,
    required this.onTap,
  });

  final int level;
  final double size;
  final Progress progress;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final completed = progress.isCompleted(level);
    final unlocked = progress.isUnlocked(level);
    final current = unlocked && !completed;
    final color = Palette.balls[(level - 1) % Palette.balls.length];
    final gift = LevelRewards.forLevel(level).gift;

    Widget face;
    if (completed) {
      // A candy ball sitting on its darker base.
      final base = Color.lerp(color, Colors.black, 0.25)!;
      face = Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.35, -0.5),
            radius: 0.95,
            colors: [Color.lerp(color, Colors.white, 0.45)!, color],
          ),
          border: Border.all(color: Colors.white, width: size * 0.05),
          boxShadow: [BoxShadow(color: base, offset: Offset(0, size * 0.07))],
        ),
        alignment: Alignment.center,
        child: Text(
          '$level',
          style: PopType.of(
            size * 0.38,
            1000,
            color: Colors.white,
            numbers: true,
          ).copyWith(shadows: [Shadow(color: base, offset: const Offset(0, 1.5))]),
        ),
      );
    } else if (current) {
      face = AnimatedBuilder(
        animation: pulse,
        builder: (context, child) {
          final t = pulse.value;
          return Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: Palette.buttonEnd, width: size * 0.07),
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.75 * (1 - t)),
                  blurRadius: 4,
                  spreadRadius: size * 0.25 * t,
                ),
                BoxShadow(color: Palette.buttonBase, offset: Offset(0, size * 0.07)),
              ],
            ),
            alignment: Alignment.center,
            child: child,
          );
        },
        child: Text(
          '$level',
          style: PopType.of(
            size * 0.4,
            1000,
            color: Palette.buttonBase,
            numbers: true,
          ),
        ),
      );
    } else {
      face = Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x33FFFFFF),
          border: Border.all(color: const Color(0x80FFFFFF), width: 2),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_rounded,
              size: size * 0.26,
              color: const Color(0xCCFFFFFF),
            ),
            Text(
              '$level',
              style: PopType.of(
                size * 0.22,
                900,
                color: const Color(0xCCFFFFFF),
                numbers: true,
              ),
            ),
          ],
        ),
      );
    }

    return Semantics(
      button: true,
      excludeSemantics: true,
      label:
          'Level $level${completed
              ? ', completed'
              : unlocked
              ? ''
              : ', locked'}',
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: face),
              // Stars earned, along the bottom edge.
              if (completed)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -size * 0.14,
                  child: _NodeStars(
                    stars: progress.starsOn(level),
                    size: size * 0.28,
                  ),
                ),
              if (gift != GiftKind.none)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Opacity(
                    opacity: completed ? 0.55 : 1,
                    child: _Badge(
                      size: gift == GiftKind.special
                          ? size * 0.46
                          : size * 0.36,
                      color: gift == GiftKind.special
                          ? Palette.accent
                          : Palette.gold,
                      icon: gift == GiftKind.special
                          ? Icons.auto_awesome_rounded
                          : Icons.card_giftcard_rounded,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.size, required this.color, required this.icon});
  final double size;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 2),
      boxShadow: [
        BoxShadow(
          color: Palette.panelShadow,
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Icon(icon, size: size * 0.62, color: Colors.white),
  );
}

/// The goal card shown before a level starts: the level, what to do, and
/// one big Play button. Nothing else.
class LevelIntro extends StatelessWidget {
  const LevelIntro({
    super.key,
    required this.level,
    required this.progress,
    required this.onPlay,
    required this.onClose,
  });

  final LevelDef level;
  final Progress progress;

  final VoidCallback onPlay;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final completed = progress.isCompleted(level.number);
    final drops = level.drops;
    return GestureDetector(
      onTap: onClose,
      child: ColoredBox(
        color: Palette.scrim.withValues(alpha: 0.4),
        child: Center(
          // Shrinks on small phones rather than running off the screen.
          child: SafeArea(
            minimum: const EdgeInsets.symmetric(vertical: 12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: GestureDetector(
                onTap: () {},
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.85, end: 1),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  builder: (context, s, child) => Transform.scale(scale: s, child: child),
                  child: Container(
                    width: 310,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
                    decoration: BoxDecoration(
                      color: Palette.card,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Palette.edge, width: 1.2),
                      boxShadow: const [
                        BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12)),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            tooltip: 'Close',
                            onPressed: onClose,
                            icon: Icon(Icons.close_rounded, color: Palette.inkSoft),
                          ),
                        ),
                        Text('LEVEL', style: PopType.panelTitle),
                        Text(
                          '${level.number}',
                          style: PopType.of(56, 1000, color: Palette.accent, numbers: true),
                        ),
                        if (completed) ...[
                          StarRow(stars: progress.starsOn(level.number), size: 28),
                          const SizedBox(height: 4),
                        ],
                        const SizedBox(height: 10),
                        for (final goal in level.goals) ...[
                          _GoalRow(goal: goal),
                          const SizedBox(height: 8),
                        ],
                        if (drops != null)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.water_drop_rounded, size: 18, color: Palette.accent),
                              const SizedBox(width: 4),
                              Text('In $drops drops', style: PopType.of(15, 900, color: Palette.inkSoft)),
                            ],
                          ),
                        const SizedBox(height: 18),
                        BigButton(
                          label: completed ? 'Play again' : 'Play',
                          icon: Icons.play_arrow_rounded,
                          onPressed: onPlay,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.goal});
  final LevelGoal goal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.well,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          GoalIcon(kind: goal.kind, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(goal.text, style: PopType.of(18, 900)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Three small stars under a finished level: gold for the ones earned.
class _NodeStars extends StatelessWidget {
  const _NodeStars({required this.stars, required this.size});
  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 3; i++)
          Icon(
            Icons.star_rounded,
            size: i == 1 ? size * 1.2 : size,
            color: i < stars ? Palette.gold : const Color(0xCCFFFFFF),
            shadows: const [
              Shadow(
                color: Color(0x66000000),
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
            ],
          ),
      ],
    );
  }
}

/// Sizes of the path map: one level per row.
class _PathMetrics {
  _PathMetrics({required this.width, required this.node});
  final double width;
  final double node;

  double get rowHeight => node * 1.45;

  /// Where along the road (centre x) level [level] sits: it winds gently
  /// from side to side.
  double xOf(int level) {
    final amplitude = (width - node) / 2 * 0.72;
    return width / 2 + amplitude * math.sin((level - 1) * 0.8);
  }

  /// Scroll offset of [level]'s row, from the bottom.
  double offsetOf(int level) => (level - 1) * rowHeight;
}

/// One level on the road, with the road coming up from the level below and
/// going on to the next one above.
class _PathRow extends StatelessWidget {
  const _PathRow({
    required this.level,
    required this.metrics,
    required this.progress,
    required this.pulse,
    required this.avatar,
    required this.onTap,
  });

  final int level;
  final _PathMetrics metrics;
  final Progress progress;
  final Animation<double> pulse;
  final String avatar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    final x = m.xOf(level);
    final completed = progress.isCompleted(level);
    final current = progress.isUnlocked(level) && !completed;
    final size = current ? m.node * 1.12 : m.node;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _RoadPainter(
              from: level == 1 ? null : (m.xOf(level - 1) + x) / 2,
              at: x,
              to: level == Campaign.count ? null : (x + m.xOf(level + 1)) / 2,
              walkedIn: level == 1 || progress.isCompleted(level - 1),
              walkedOut: completed,
              width: m.node * 0.2,
            ),
          ),
        ),
        Positioned(
          left: x - size / 2,
          top: (m.rowHeight - size) / 2,
          child: _LevelNode(
            level: level,
            size: size,
            progress: progress,
            pulse: pulse,
            onTap: onTap,
          ),
        ),
        // You are here: your picture bobs above the next level.
        if (current)
          Positioned(
            left: x - m.node * 0.36,
            top: (m.rowHeight - size) / 2 - m.node * 0.78,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: pulse,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, -4 * math.sin(pulse.value * math.pi * 2).abs()),
                  child: child,
                ),
                child: PlayerAvatar(avatar: avatar, frame: progress.frame, size: m.node * 0.72),
              ),
            ),
          ),
      ],
    );
  }
}

/// The road through a row: up from the bottom edge at [from], through the
/// level at [at], out of the top edge at [to]. The part already travelled is
/// solid white; the rest is a soft dashed line.
class _RoadPainter extends CustomPainter {
  _RoadPainter({
    this.from,
    required this.at,
    this.to,
    required this.walkedIn,
    required this.walkedOut,
    required this.width,
  });
  final double? from;
  final double at;
  final double? to;
  final bool walkedIn;
  final bool walkedOut;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = Offset(at, size.height / 2);
    void road(Path path, bool walked) {
      if (walked) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = width + 6
            ..color = const Color(0x33FFFFFF),
        );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = width
            ..color = const Color(0xF2FFFFFF),
        );
        return;
      }
      // Dashes along the path.
      final dash = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width * 0.55
        ..color = const Color(0x8CFFFFFF);
      for (final metric in path.computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += width * 1.6) {
          canvas.drawPath(metric.extractPath(d, math.min(d + width * 0.7, metric.length)), dash);
        }
      }
    }

    final f = from;
    if (f != null) {
      road(
        Path()
          ..moveTo(f, size.height)
          ..quadraticBezierTo(at, size.height * 0.92, mid.dx, mid.dy),
        walkedIn,
      );
    }
    final t = to;
    if (t != null) {
      road(
        Path()
          ..moveTo(mid.dx, mid.dy)
          ..quadraticBezierTo(at, size.height * 0.08, t, 0),
        walkedOut,
      );
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.from != from ||
      old.at != at ||
      old.to != to ||
      old.walkedIn != walkedIn ||
      old.walkedOut != walkedOut ||
      old.width != width;
}

/// Soft white clouds on both sides of the road, drifting with the map more
/// slowly than the levels, so it feels deep.
class _Clouds extends StatelessWidget {
  const _Clouds({required this.scroll});
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _CloudPainter(scroll));
}

class _CloudPainter extends CustomPainter {
  _CloudPainter(this.scroll) : super(repaint: scroll);
  final ScrollController scroll;

  @override
  void paint(Canvas canvas, Size size) {
    final offset = scroll.hasClients ? scroll.offset : 0.0;
    final paint = Paint()..color = const Color(0x40FFFFFF);
    const gap = 260.0;
    // Clouds move at half the map's speed.
    final shift = (offset * 0.5) % gap;
    for (var i = -1; i < size.height / gap + 2; i++) {
      final y = size.height - i * gap + shift - gap;
      final left = (i + (offset * 0.5 ~/ gap)).isEven;
      final x = left ? size.width * 0.08 : size.width * 0.86;
      final w = size.width * 0.16;
      for (final (dx, dy, r) in [(0.0, 0.0, 0.42), (0.35, -0.18, 0.5), (0.72, 0.0, 0.38)]) {
        canvas.drawCircle(Offset(x + (dx - 0.36) * w, y + dy * w), r * w, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_CloudPainter old) => false;
}
