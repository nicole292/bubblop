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
import 'slow_clock.dart';
import 'type.dart';

/// The level map: one candy road winding up the screen through lands
/// (candy, forest, beach, space; 20 levels each), level 1 at the
/// bottom. Finished levels are glossy candy balls with their stars on top,
/// the next one is white and glows with your character above it, locked
/// ones are frosted glass. Every 10th level is a bigger boss. Gift badges
/// mark the levels with gifts. Tapping a level opens its goal card.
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

class LevelSelectScreenState extends State<LevelSelectScreen> {
  late final _pulse = SlowClock(const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pulse.follow(context);
  }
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
      _refuse('Complete level ${widget.progress.currentLevel} to unlock the next one!');
      return;
    }
    widget.onTap();
    setState(() => _open = level);
  }

  /// Says why something on the map can't be opened yet.
  void _refuse(String why) {
      widget.onDeny();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              why,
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
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.progress;
    final visible = progress.visibleLevels;
    // Rows of cloud over the levels still hidden.
    final clouds = visible < Campaign.count ? _CloudBank.rows : 0;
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
                        screen: constraints.maxWidth,
                      );
                      return Stack(
                        children: [
                          // Soft clouds drifting by on both sides.
                          Positioned.fill(child: IgnorePointer(child: _Clouds(scroll: _scroll))),
                          ShaderMask(
                            // Soft top and bottom edges as the map scrolls.
                            shaderCallback: (rect) => const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00FFFFFF), Colors.white, Colors.white, Color(0x00FFFFFF)],
                              stops: [0, 0.05, 0.95, 1],
                            ).createShader(rect),
                            blendMode: BlendMode.dstIn,
                            child: ListView.builder(
                            controller: _scroll,
                            // Level 1 at the bottom: the road climbs up.
                            reverse: true,
                            // Full width, so each land's colours and scenery
                            // reach the edges.
                            padding: const EdgeInsets.fromLTRB(0, 28, 0, 24),
                            itemCount: visible + clouds,
                            // Every row has the same height, so a long map scrolls smoothly.
                            itemExtent: m.rowHeight,
                            itemBuilder: (context, i) => i >= visible
                                ? _CloudBank(
                                    row: i - visible,
                                    lastLevel: visible,
                                    onTap: () => _refuse('Finish level $visible to clear the clouds!'),
                                  )
                                : _PathRow(
                              level: i + 1,
                              metrics: m,
                              progress: progress,
                              pulse: _pulse,
                              avatar: widget.avatar,
                              onTap: () => _tapLevel(i + 1),
                            ),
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

/// A level on the map: a glossy candy ball. Finished ones are in the ball
/// colours with their stars on top, the next one is white and glows, locked
/// ones are frosted glass. Every 10th level is a bigger gold-ringed boss.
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

  static bool isBoss(int level) => level % 10 == 0;

  @override
  Widget build(BuildContext context) {
    final completed = progress.isCompleted(level);
    final unlocked = progress.isUnlocked(level);
    final skipped = progress.isSkipped(level);
    final current = unlocked && !completed && !skipped;
    final boss = isBoss(level);
    final color = Palette.balls[(level - 1) % Palette.balls.length];
    final gift = LevelRewards.forLevel(level).gift;

    Widget number(Color c, double k, {Color? shadow}) => FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: size * 0.12),
            child: Text(
              '$level',
              style: PopType.of(size * k, 1000, color: c, numbers: true)
                  .copyWith(shadows: shadow == null ? null : [Shadow(color: shadow, offset: const Offset(0, 1.5))]),
            ),
          ),
        );

    Widget face;
    if (completed) {
      final dark = Color.lerp(color, Colors.black, 0.3 * Palette.shade)!;
      face = _Glossy(color: color, size: size, rim: boss ? Palette.gold : Colors.white, child: number(Colors.white, 0.38, shadow: dark));
    } else if (current) {
      face = AnimatedBuilder(
        animation: pulse,
        builder: (context, child) {
          final t = pulse.value;
          return DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.8 * (1 - t)),
                  blurRadius: 6,
                  spreadRadius: size * 0.28 * t,
                ),
              ],
            ),
            child: child,
          );
        },
        child: _Glossy(
          color: Colors.white,
          size: size,
          rim: boss ? Palette.gold : Palette.buttonEnd,
          rimWidth: 0.09,
          child: number(Palette.buttonBase, 0.4),
        ),
      );
    } else if (skipped) {
      // Passed with coins: open to win later.
      face = _Glossy(color: Colors.white, size: size, rim: const Color(0xFFB9A8FF), child: number(Palette.accent, 0.36));
    } else {
      // A pale, sleepy candy still waiting to be reached.
      face = _Glossy(
        color: const Color(0xFFDDE1F8),
        size: size,
        rim: boss ? const Color(0xFFFFE08A) : Colors.white,
        child: number(const Color(0xFF9EA5D6), 0.34),
      );
    }

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Level $level${boss ? ', boss' : ''}${completed ? ', completed' : skipped ? ', skipped' : unlocked ? '' : ', locked'}',
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: face),
              // Stars earned, in a little arc on top.
              if (completed)
                Positioned(
                  left: -size * 0.2,
                  right: -size * 0.2,
                  top: -size * 0.3,
                  child: _NodeStars(stars: progress.starsOn(level), size: size * 0.3),
                ),
              if (!unlocked || skipped)
                Positioned(
                  right: -size * 0.02,
                  bottom: -size * 0.02,
                  child: Container(
                    width: size * 0.34,
                    height: size * 0.34,
                    decoration: BoxDecoration(
                      color: skipped ? Palette.accent : const Color(0xFF8C93C8),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Icon(skipped ? Icons.fast_forward_rounded : Icons.lock_rounded, size: size * 0.19, color: Colors.white),
                  ),
                ),
              if (boss)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -size * 0.16,
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: size * 0.1, vertical: 1),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Palette.buttonStart, Palette.buttonEnd]),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text('BOSS', style: PopType.of(size * 0.15, 1000, color: Colors.white, spacing: 0.6)),
                    ),
                  ),
                ),
              if (gift != GiftKind.none)
                Positioned(
                  right: -size * 0.12,
                  top: size * 0.02,
                  child: Opacity(
                    opacity: completed ? 0.55 : 1,
                    child: _Badge(
                      size: gift == GiftKind.special ? size * 0.42 : size * 0.34,
                      color: gift == GiftKind.special ? Palette.accent : Palette.gold,
                      icon: gift == GiftKind.special ? Icons.auto_awesome_rounded : Icons.card_giftcard_rounded,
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

/// A shiny 3D candy ball: a darker base underneath, a soft gradient, a rim
/// and a glossy highlight.
class _Glossy extends StatelessWidget {
  const _Glossy({required this.color, required this.size, required this.rim, required this.child, this.rimWidth = 0.06});
  final Color color;
  final double size;
  final Color rim;
  final double rimWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final white = color == Colors.white;
    final base = white ? const Color(0xFFD9DDF2) : Color.lerp(color, Colors.black, 0.3 * Palette.shade)!;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Soft shadow on the ground.
        Positioned(
          left: size * 0.1,
          right: size * 0.1,
          bottom: -size * 0.12,
          height: size * 0.18,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x33000000),
              borderRadius: BorderRadius.all(Radius.elliptical(size, size * 0.18)),
            ),
          ),
        ),
        Positioned.fill(
          top: size * 0.08,
          bottom: -size * 0.08,
          child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: Color.lerp(rim, Colors.black, 0.22))),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.3, -0.45),
                radius: 1.0,
                colors: white
                    ? [Colors.white, const Color(0xFFF2F3FF), base]
                    : [Color.lerp(color, Colors.white, 0.5 * Palette.shine)!, color, base],
                stops: const [0, 0.6, 1],
              ),
              border: Border.all(color: rim, width: size * rimWidth),
            ),
          ),
        ),
        // Glossy highlight.
        Positioned(
          left: size * 0.2,
          top: size * 0.12,
          width: size * 0.36,
          height: size * 0.2,
          child: Transform.rotate(
            angle: -0.5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: (white ? 0.9 : 0.55) * Palette.shine),
                borderRadius: BorderRadius.all(Radius.elliptical(size * 0.36, size * 0.2)),
              ),
            ),
          ),
        ),
        Positioned.fill(child: Center(child: child)),
      ],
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

/// Three stars in a little arc on top of a finished level: gold for the
/// ones earned.
class _NodeStars extends StatelessWidget {
  const _NodeStars({required this.stars, required this.size});
  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    Widget star(int i) => Icon(
          Icons.star_rounded,
          size: i == 1 ? size * 1.25 : size,
          color: i < stars ? Palette.gold : const Color(0xE6FFFFFF),
          shadows: const [Shadow(color: Color(0x80000000), blurRadius: 3, offset: Offset(0, 1))],
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Transform.translate(offset: Offset(size * 0.05, size * 0.22), child: Transform.rotate(angle: -0.3, child: star(0))),
        star(1),
        Transform.translate(offset: Offset(-size * 0.05, size * 0.22), child: Transform.rotate(angle: 0.3, child: star(2))),
      ],
    );
  }
}

/// Sizes of the path map: one level per row, the road in the middle
/// [width] of the full [screen] width.
class _PathMetrics {
  _PathMetrics({required this.width, required this.node, required this.screen});
  final double width;
  final double node;
  final double screen;

  // Whole pixels, so the rows' colours meet without seams.
  double get rowHeight => (node * 1.55).roundToDouble();

  double get inset => (screen - width) / 2;

  /// Where along the road (centre x, on the whole screen) level [level]
  /// sits: it winds gently from side to side.
  double xOf(int level) {
    final amplitude = (width - node) / 2 * 0.72;
    return inset + width / 2 + amplitude * math.sin((level - 1) * 0.8);
  }

  /// Scroll offset of [level]'s row, from the bottom.
  double offsetOf(int level) => (level - 1) * rowHeight;
}

/// The lands the road climbs through, 20 levels each, then round again.
/// Each tints the sky a little and has its own things by the road.
enum _Zone {
  candy(Color(0x52FF8FC8)),
  forest(Color(0x4D5ED38A)),
  beach(Color(0x5C3FD0E0)),
  space(Color(0x8C2A1F80));

  const _Zone(this.tint);
  final Color tint;

  static const levels = 20;

  static _Zone of(int level) => values[((level - 1) ~/ levels) % values.length];

  /// The tint at a point [p] on the map (in levels), blending softly into
  /// the next land over a few levels.
  static Color tintAt(double p) {
    final u = (p - 0.5) / levels;
    final z = u.floor();
    final f = u - z;
    Color c(int i) => values[i % values.length].tint;
    if (f < 0.15 && z > 0) return Color.lerp(c(z - 1), c(z), 0.5 + f / 0.3)!;
    if (f > 0.85) return Color.lerp(c(z), c(z + 1), (f - 0.85) / 0.3)!;
    return c(z);
  }
}

/// One level on the road, with the road coming up from the level below and
/// going on to the next one above, and the land around it.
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
    final passed = completed || progress.isSkipped(level);
    final current = progress.isUnlocked(level) && !passed;
    final boss = _LevelNode.isBoss(level);
    final size = m.node * (boss ? 1.16 : 1) * (current ? 1.08 : 1);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _ScenePainter(level: level, roadX: x, node: m.node),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _RoadPainter(
              from: level == 1 ? null : (m.xOf(level - 1) + x) / 2,
              at: x,
              to: level == Campaign.count ? null : (x + m.xOf(level + 1)) / 2,
              walkedIn: level == 1 || progress.isCompleted(level - 1) || progress.isSkipped(level - 1),
              walkedOut: passed,
              width: m.node * 0.3,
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
        // You are here: your character bobs at the next level's shoulder,
        // on the side away from where the road goes next.
        if (current)
          Positioned(
            left: x - m.node * 0.4 - (level < Campaign.count && m.xOf(level + 1) > x ? 1 : -1) * size * 0.62,
            top: (m.rowHeight - size) / 2 - m.node * 0.5,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: pulse,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, -5 * math.sin(pulse.value * math.pi * 2).abs()),
                  child: child,
                ),
                child: PlayerAvatar(avatar: avatar, size: m.node * 0.8),
              ),
            ),
          ),
      ],
    );
  }
}

/// The road through a row: up from the bottom edge at [from], through the
/// level at [at], out of the top edge at [to]. The part already travelled is
/// a candy stripe in the button colours; the rest is a frosted lane with
/// dots down the middle.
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
    final rect = Offset.zero & size;
    Paint stroke(double w, Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w
      ..color = c;
    void dashes(Path path, double w, double step, Color color, {double len = 0.5}) {
      final p = stroke(w, color);
      for (final metric in path.computeMetrics()) {
        for (var d = step * 0.25; d < metric.length; d += step) {
          canvas.drawPath(metric.extractPath(d, math.min(d + step * len, metric.length)), p);
        }
      }
    }

    void road(Path path, bool walked) {
      if (walked) {
        canvas.drawPath(path.shift(const Offset(0, 3)), stroke(width + 8, const Color(0x332A1F80)));
        canvas.drawPath(path, stroke(width + 8, Colors.white));
        canvas.drawPath(
          path,
          stroke(width, Colors.white)
            ..shader = const LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: [Palette.buttonStart, Palette.buttonEnd],
            ).createShader(rect),
        );
        dashes(path, width * 0.2, width * 1.3, const Color(0xCCFFFFFF));
        return;
      }
      canvas.drawPath(path, stroke(width + 6, const Color(0x40FFFFFF)));
      canvas.drawPath(path, stroke(width, const Color(0x38FFFFFF)));
      dashes(path, width * 0.24, width * 1.1, const Color(0xBFFFFFFF), len: 0.01);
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

/// The land around one row: the zone's tint across the whole width, and
/// now and then something by the road (a lollipop, a tree, a palm, a
/// planet…) on the side away from it.
class _ScenePainter extends CustomPainter {
  _ScenePainter({required this.level, required this.roadX, required this.node});
  final int level;
  final double roadX;
  final double node;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [_Zone.tintAt(level - 0.5), _Zone.tintAt(level + 0.5)],
        ).createShader(rect),
    );
    final zone = _Zone.of(level);
    final seed = (level * 7919) % 1009;
    if (zone == _Zone.space) {
      // Tiny twinkles all over.
      final dot = Paint()..color = const Color(0xB3FFFFFF);
      for (var i = 0; i < 4; i++) {
        final h = (seed * (i + 3) * 131) % 997;
        canvas.drawCircle(Offset(size.width * (h % 100) / 100, size.height * ((h ~/ 10) % 100) / 100), 1 + (h % 3) * 0.6, dot);
      }
    }
    // Something by the road on every other row.
    if (level.isOdd) return;
    final right = roadX < size.width / 2;
    final gap = right ? size.width - roadX - node * 0.65 : roadX - node * 0.65;
    final s = math.min(gap * 0.85, node * 1.05);
    if (s < 26) return;
    final cx = right ? size.width - gap / 2 : gap / 2;
    final c = Offset(cx + (seed % 9 - 4), size.height * 0.5);
    _Scenery.draw(canvas, zone, seed % 3, c, s);
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.level != level || old.roadX != roadX || old.node != node;
}

/// Little drawings of things by the road, centred on [c], about [s] tall.
abstract final class _Scenery {
  static Paint _fill(Color c) => Paint()..color = c;

  static void draw(Canvas canvas, _Zone zone, int kind, Offset c, double s) {
    // A soft shadow under everything.
    canvas.drawOval(Rect.fromCenter(center: c + Offset(0, s * 0.47), width: s * 0.7, height: s * 0.12), _fill(const Color(0x26000000)));
    switch (zone) {
      case _Zone.candy:
        if (kind == 1) {
          _gumdrop(canvas, c, s);
        } else {
          _lollipop(canvas, c, s);
        }
      case _Zone.forest:
        switch (kind) {
          case 0:
            _tree(canvas, c, s);
          case 1:
            _pine(canvas, c, s);
          default:
            _mushroom(canvas, c, s);
        }
      case _Zone.beach:
        switch (kind) {
          case 0:
            _palm(canvas, c, s);
          case 1:
            _starfish(canvas, c, s);
          default:
            _umbrella(canvas, c, s);
        }
      case _Zone.space:
        switch (kind) {
          case 0:
            _planet(canvas, c, s);
          case 1:
            _moon(canvas, c, s);
          default:
            _rocket(canvas, c, s);
        }
    }
  }

  static void _lollipop(Canvas canvas, Offset c, double s) {
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(c.dx - s * 0.04, c.dy - s * 0.1, s * 0.08, s * 0.58), Radius.circular(s * 0.04)),
        _fill(Colors.white));
    final h = c + Offset(0, -s * 0.18);
    canvas.drawCircle(h, s * 0.3, _fill(const Color(0xFFFF5C8A)));
    final swirl = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round
      ..color = Colors.white;
    for (final (r, a) in [(0.22, 0.0), (0.14, 2.0), (0.07, 4.0)]) {
      canvas.drawArc(Rect.fromCircle(center: h, radius: s * r), a, 4.2, false, swirl);
    }
  }

  static void _gumdrop(Canvas canvas, Offset c, double s) {
    for (final (dx, col, k) in [(-0.2, const Color(0xFF2ED573), 0.8), (0.15, const Color(0xFFFFA62B), 1.0)]) {
      final w = s * 0.5 * k;
      final base = c + Offset(s * dx, s * 0.45);
      final path = Path()
        ..moveTo(base.dx - w / 2, base.dy)
        ..quadraticBezierTo(base.dx - w / 2, base.dy - w * 1.1, base.dx, base.dy - w * 1.1)
        ..quadraticBezierTo(base.dx + w / 2, base.dy - w * 1.1, base.dx + w / 2, base.dy)
        ..close();
      canvas.drawPath(path, _fill(col));
      for (var i = 0; i < 4; i++) {
        canvas.drawCircle(base + Offset((i - 1.5) * w * 0.2, -w * (0.3 + (i % 2) * 0.35)), s * 0.025, _fill(const Color(0xCCFFFFFF)));
      }
    }
  }

  static void _tree(Canvas canvas, Offset c, double s) {
    canvas.drawRect(Rect.fromLTWH(c.dx - s * 0.06, c.dy + s * 0.05, s * 0.12, s * 0.42), _fill(const Color(0xFF9A6A3C)));
    for (final (dx, dy, r, col) in [
      (-0.16, -0.02, 0.22, const Color(0xFF2EAE62)),
      (0.16, -0.02, 0.22, const Color(0xFF2EAE62)),
      (0.0, -0.2, 0.27, const Color(0xFF41C878)),
    ]) {
      canvas.drawCircle(c + Offset(s * dx, s * dy), s * r, _fill(col));
    }
    canvas.drawCircle(c + Offset(-s * 0.08, -s * 0.3), s * 0.07, _fill(const Color(0x59FFFFFF)));
  }

  static void _pine(Canvas canvas, Offset c, double s) {
    canvas.drawRect(Rect.fromLTWH(c.dx - s * 0.05, c.dy + s * 0.3, s * 0.1, s * 0.17), _fill(const Color(0xFF8A5A30)));
    for (var i = 0; i < 3; i++) {
      final top = c.dy - s * 0.48 + i * s * 0.22;
      final w = s * (0.32 + i * 0.12);
      final path = Path()
        ..moveTo(c.dx, top)
        ..lineTo(c.dx + w / 2, top + s * 0.34)
        ..lineTo(c.dx - w / 2, top + s * 0.34)
        ..close();
      canvas.drawPath(path, _fill(const Color(0xFF239A57)));
    }
  }

  static void _mushroom(Canvas canvas, Offset c, double s) {
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(c.dx - s * 0.1, c.dy, s * 0.2, s * 0.46), Radius.circular(s * 0.08)),
        _fill(const Color(0xFFFFF3E0)));
    final cap = Path()
      ..moveTo(c.dx - s * 0.38, c.dy + s * 0.04)
      ..quadraticBezierTo(c.dx - s * 0.36, c.dy - s * 0.42, c.dx, c.dy - s * 0.42)
      ..quadraticBezierTo(c.dx + s * 0.36, c.dy - s * 0.42, c.dx + s * 0.38, c.dy + s * 0.04)
      ..close();
    canvas.drawPath(cap, _fill(const Color(0xFFFF4757)));
    for (final (dx, dy, r) in [(-0.18, -0.1, 0.06), (0.06, -0.26, 0.07), (0.2, -0.06, 0.05)]) {
      canvas.drawCircle(c + Offset(s * dx, s * dy), s * r, _fill(Colors.white));
    }
  }

  static void _palm(Canvas canvas, Offset c, double s) {
    final trunk = Path()
      ..moveTo(c.dx - s * 0.02, c.dy + s * 0.47)
      ..quadraticBezierTo(c.dx + s * 0.12, c.dy, c.dx + s * 0.02, c.dy - s * 0.3);
    canvas.drawPath(
        trunk,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.1
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFC08A50));
    final top = c + Offset(s * 0.02, -s * 0.3);
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + (i - 2) * 0.62;
      canvas.save();
      canvas.translate(top.dx, top.dy);
      canvas.rotate(a + math.pi / 2);
      canvas.drawOval(Rect.fromLTWH(-s * 0.08, -s * 0.36, s * 0.16, s * 0.36), _fill(i.isEven ? const Color(0xFF2EAE62) : const Color(0xFF41C878)));
      canvas.restore();
    }
    canvas.drawCircle(top + Offset(-s * 0.04, s * 0.05), s * 0.05, _fill(const Color(0xFF7A4A2A)));
    canvas.drawCircle(top + Offset(s * 0.05, s * 0.06), s * 0.05, _fill(const Color(0xFF7A4A2A)));
  }

  static Path _starPath(Offset c, double r, double inner, int points) {
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final a = -math.pi / 2 + i * math.pi / points;
      final rr = i.isEven ? r : r * inner;
      final p = c + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  static void _starfish(Canvas canvas, Offset c, double s) {
    final at = c + Offset(0, s * 0.15);
    final path = _starPath(at, s * 0.34, 0.45, 5);
    canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFFF8A4C)
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.fill);
    canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFFF8A4C)
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = s * 0.08
          ..style = PaintingStyle.stroke);
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * math.pi * 2 / 5;
      canvas.drawCircle(at + Offset(math.cos(a), math.sin(a)) * s * 0.16, s * 0.025, _fill(const Color(0xFFFFE0C8)));
    }
  }

  static void _umbrella(Canvas canvas, Offset c, double s) {
    canvas.drawLine(c + Offset(0, -s * 0.2), c + Offset(s * 0.04, s * 0.47),
        Paint()
          ..strokeWidth = s * 0.05
          ..color = Colors.white);
    final dome = Rect.fromCenter(center: c + Offset(0, -s * 0.12), width: s * 0.84, height: s * 0.64);
    const cols = [Color(0xFFFF4757), Colors.white, Color(0xFF1E90FF), Colors.white, Color(0xFFFF4757)];
    for (var i = 0; i < 5; i++) {
      canvas.drawArc(dome, math.pi + i * math.pi / 5, math.pi / 5, true, _fill(cols[i]));
    }
  }

  static void _planet(Canvas canvas, Offset c, double s) {
    final r = s * 0.26;
    final ring = Rect.fromCenter(center: c, width: s * 0.95, height: s * 0.26);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.05
      ..color = const Color(0xFFFFD23F);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.35);
    canvas.translate(-c.dx, -c.dy);
    canvas.drawArc(ring, math.pi, math.pi, false, ringPaint);
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = const RadialGradient(center: Alignment(-0.4, -0.4), colors: [Color(0xFFFF9FD0), Color(0xFFB04BD8)])
              .createShader(Rect.fromCircle(center: c, radius: r)));
    canvas.drawArc(ring, 0, math.pi, false, ringPaint);
    canvas.restore();
  }

  static void _moon(Canvas canvas, Offset c, double s) {
    final r = s * 0.3;
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      Path()..addOval(Rect.fromCircle(center: c + Offset(r * 0.55, -r * 0.3), radius: r * 0.85)),
    );
    canvas.drawPath(moon, _fill(const Color(0xFFFFE27A)));
    canvas.drawPath(_starPath(c + Offset(s * 0.3, s * 0.25), s * 0.09, 0.4, 4), _fill(Colors.white));
  }

  static void _rocket(Canvas canvas, Offset c, double s) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(0.5);
    final body = Path()
      ..moveTo(0, -s * 0.42)
      ..quadraticBezierTo(s * 0.18, -s * 0.2, s * 0.14, s * 0.2)
      ..lineTo(-s * 0.14, s * 0.2)
      ..quadraticBezierTo(-s * 0.18, -s * 0.2, 0, -s * 0.42)
      ..close();
    // Flame.
    final flame = Path()
      ..moveTo(-s * 0.09, s * 0.2)
      ..quadraticBezierTo(0, s * 0.5, s * 0.09, s * 0.2)
      ..close();
    canvas.drawPath(flame, _fill(const Color(0xFFFFA62B)));
    for (final side in [-1.0, 1.0]) {
      final fin = Path()
        ..moveTo(side * s * 0.13, s * 0.02)
        ..lineTo(side * s * 0.26, s * 0.24)
        ..lineTo(side * s * 0.12, s * 0.2)
        ..close();
      canvas.drawPath(fin, _fill(const Color(0xFFFF4757)));
    }
    canvas.drawPath(body, _fill(Colors.white));
    canvas.drawCircle(Offset(0, -s * 0.12), s * 0.07, _fill(const Color(0xFF4CD6F0)));
    canvas.restore();
  }
}

/// Thick clouds over the levels still to come: ten levels show at a time,
/// and finishing them clears the clouds from the next ten.
class _CloudBank extends StatelessWidget {
  const _CloudBank({required this.row, required this.lastLevel, required this.onTap});

  /// Enough to hide what's above, without a long empty scroll.
  static const rows = 3;

  /// 0 for the edge, just above the last level shown.
  final int row;
  final int lastLevel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        excludeSemantics: true,
        label: row == 0 ? 'More levels hidden in the clouds' : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: CustomPaint(
            painter: _CloudBankPainter(row, Palette.dark),
            child: row != 1
                ? null
                : Center(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      decoration: BoxDecoration(
                        color: Palette.card,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.lock_rounded, color: Palette.accent, size: 20),
                            const SizedBox(width: 6),
                            Text('Finish level $lastLevel to clear the clouds!', style: PopType.of(15, 1000)),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      );
}

/// One fluffy cloud, [w] wide, sitting on a flat base at [base]: a single
/// outline, so see-through clouds show no overlaps.
Path _cloud(Offset base, double w) {
  Rect puff(double x, double y, double r) => Rect.fromCircle(center: base + Offset(x * w, y * w), radius: r * w);
  return Path()
    ..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(base.dx - w * 0.5, base.dy - w * 0.2, base.dx + w * 0.5, base.dy), Radius.circular(w * 0.1)))
    ..addOval(puff(-0.27, -0.17, 0.15))
    ..addOval(puff(-0.05, -0.27, 0.21))
    ..addOval(puff(0.23, -0.19, 0.17));
}

/// A bright sky the road disappears into, with separate fluffy clouds
/// floating in front of it.
class _CloudBankPainter extends CustomPainter {
  _CloudBankPainter(this.row, this.dark);
  final int row;
  final bool dark;

  /// Each row's clouds, back to front: middle and width (shares of the row's
  /// width) and base (a share of its height).
  static const _rows = [
    [(0.30, 0.34, 0.62), (0.74, 0.40, 0.60), (0.04, 0.46, 1.02), (0.52, 0.42, 1.06), (0.98, 0.44, 1.0)],
    [(0.08, 0.36, 0.44), (0.92, 0.40, 0.56)],
    [(0.36, 0.34, 0.60), (0.80, 0.28, 0.40), (0.02, 0.30, 0.88)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final low = dark ? const Color(0xFF4453A8) : const Color(0xFFA9D8FF);
    final high = dark ? const Color(0xFF2C3680) : const Color(0xFF86BDFF);
    Color sky(double t) => Color.lerp(low, high, t.clamp(0.0, 1.0))!;
    const rows = _CloudBank.rows;
    // The top row carries on up past the end of the map.
    final rect = Rect.fromLTRB(0, row == rows - 1 ? -60 : -1, size.width, size.height + (row == 0 ? 0 : 1));
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          // The land fades away into the sky.
          colors: row == 0 ? [low.withValues(alpha: 0), low, sky(1 / rows)] : [sky(row / rows), sky((row + 1) / rows)],
          stops: row == 0 ? const [0, 0.55, 1] : null,
        ).createShader(rect),
    );
    // The tops of the row below reach into this one, which covers them.
    if (row > 0) {
      canvas.save();
      canvas.clipRect(rect);
      _paintClouds(canvas, size, row - 1, size.height);
      canvas.restore();
    }
    _paintClouds(canvas, size, row, 0);
  }

  void _paintClouds(Canvas canvas, Size size, int row, double down) {
    for (final (x, w, y) in _rows[row]) {
      final base = Offset(x * size.width, y * size.height + down);
      final width = w * size.width;
      final path = _cloud(base, width);
      canvas.drawPath(path.shift(Offset(0, width * 0.025)), Paint()..color = const Color(0x1F2A3F8F));
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark ? const [Color(0xFF8E9BE6), Color(0xFF6170C4)] : const [Color(0xFFFFFFFF), Color(0xFFE3EBFF)],
            stops: const [0.35, 1],
          ).createShader(path.getBounds()),
      );
    }
  }

  @override
  bool shouldRepaint(_CloudBankPainter old) => old.row != row || old.dark != dark;
}

/// Faint clouds on both sides of the road, drifting with the map more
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
      canvas.drawPath(_cloud(Offset(size.width * (left ? 0.08 : 0.9), y), size.width * 0.26), paint);
    }
  }

  @override
  bool shouldRepaint(_CloudPainter old) => false;
}
