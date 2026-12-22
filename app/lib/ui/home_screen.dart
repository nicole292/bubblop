import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/faces.dart';
import '../dev/shot_driver.dart';
import '../game/palette.dart';
import '../progress/cosmetics.dart';
import '../app_info.dart';
import '../online/online.dart';
import '../services/links.dart';
import '../progress/progress.dart';
import '../render/orb_sprites.dart';
import '../services/settings.dart';
import 'buttons.dart';
import 'glass.dart';
import 'letter_sheet.dart';
import 'avatar.dart';
import 'daily_gift_sheet.dart';
import 'lucky_spin.dart';
import 'settings_sheet.dart';
import 'shop_sheet.dart';
import 'orb_icon.dart';
import 'swatches.dart';
import 'slow_clock.dart';
import 'type.dart';

/// The first thing players see: a light, glowing sky with glossy balls
/// drifting up, the bouncing logo, coins and best score, one big shining
/// Levels button, Classic (no goals, just play) below it, and three quiet
/// round buttons (achievements, style, how to play). Nothing to read,
/// nothing to sign up for.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.settings,
    required this.progress,
    required this.sprites,
    required this.onLevels,
    required this.onMap,
    required this.onClassic,
    required this.online,
    required this.onRanks,
    required this.onSpinWin,
    required this.onStyle,
    required this.onHowToPlay,
    required this.onErased,
    required this.onTap,
  });

  final Settings settings;
  final Progress progress;
  final OrbSprites? sprites;
  final VoidCallback onLevels;

  /// Opens the level map (no level card).
  final VoidCallback onMap;
  final VoidCallback onClassic;

  final Online online;

  /// Opens the leaderboards.
  final VoidCallback onRanks;

  /// The weekly wheel gave a prize.
  final VoidCallback onSpinWin;
  final VoidCallback onStyle;
  final VoidCallback onHowToPlay;

  /// The player deleted all their data (Settings).
  final VoidCallback onErased;
  final VoidCallback onTap;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final _clock = SlowClock(const Duration(seconds: 6));

  /// A slow minute-long loop for the drifting balls.
  late final _drift = SlowClock(const Duration(minutes: 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _clock.follow(context);
    _drift.follow(context);
  }

  @override
  void initState() {
    super.initState();
    _life; // Starts listening.
    // Today's gift pops up once, when the game opens to the home screen.
    // (Not in developer screenshot runs.)
    if (!DevPhone.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _greet();
      });
    }
  }

  /// Today's gift, then last week's leaderboard prize if there is one, then
  /// letters from the studio.
  Future<void> _greet() async {
    await showDailyGift(context, progress: widget.progress, onOpen: widget.onTap);
    final prize = await widget.online.pendingPrize();
    if (prize != null && mounted) {
      final (rank, coins) = prize;
      await showWeeklyPrize(context, rank: rank, coins: coins);
      widget.online.claimPrize(widget.progress, coins);
      widget.onSpinWin();
    }
    _greeted = true;
    await _letters();
  }

  /// How many lines of news are under the logo.
  int get _newsCount {
    final now = DateTime.now();
    return [widget.online.boost(now) != null, widget.online.sale(now) != null, widget.online.updateReady].where((x) => x).length;
  }

  bool _greeted = false;
  bool _reading = false;

  /// Shows new letters one by one; they stay in the mailbox afterwards.
  Future<void> _letters() async {
    if (_reading || !mounted) return;
    _reading = true;
    try {
      for (final letter in await widget.online.newLetters()) {
        if (!mounted) return;
        await showLetter(context, letter);
        widget.online.open(letter, widget.progress);
        if (letter.hasGift) widget.onSpinWin();
      }
    } finally {
      _reading = false;
    }
  }

  /// Back from another app: look again, unless something is open on top.
  late final _life = AppLifecycleListener(onResume: () {
    if (_greeted && mounted && (ModalRoute.of(context)?.isCurrent ?? true)) _letters();
  });

  @override
  void dispose() {
    _life.dispose();
    _clock.dispose();
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.skyTop, Palette.skyMid, Palette.skyBottom],
        ),
      ),
      child: Stack(
        children: [
          // A soft light behind the logo (fainter at night).
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.3),
                  radius: 0.75,
                  colors: [
                    Color(Palette.dark ? 0x26FFFFFF : 0x66FFFFFF),
                    const Color(0x00FFFFFF),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: FloatingBalls(clock: _drift, sprites: widget.sprites),
          ),
          SafeArea(
            child: ListenableBuilder(
              listenable: Listenable.merge([settings, widget.progress, widget.online]),
              builder: (context, _) => _FitHeight(
                height: 680.0 + 41 * _newsCount,
                child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Row(
                      children: [
                        // Money at the top; points (the best score) are in
                        // the middle, under Classic, so they never mix up.
                        // Tapping the coins opens the shop.
                        GestureDetector(
                          onTap: () {
                            widget.onTap();
                            showShop(context, progress: widget.progress);
                          },
                          child: CoinChip(coins: widget.progress.coins),
                        ),
                        const Spacer(),
                        // The leaderboards, top right: your character and a trophy.
                        _RanksButton(
                          avatar: widget.online.avatar,
                          onPressed: widget.onRanks,
                        ),
                        const SizedBox(width: 10),
                        // Sound, look, help and privacy, all behind one button.
                        GlassIconButton(
                          icon: Icons.settings_rounded,
                          tooltip: 'Settings',
                          onPressed: () {
                            widget.onTap();
                            showSettingsSheet(
                              context,
                              settings: settings,
                              online: widget.online,
                              progress: widget.progress,
                              onTap: widget.onTap,
                              onHowToPlay: widget.onHowToPlay,
                              onErased: widget.onErased,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  // The weekly wheel floats on the left, under the coins, and
                  // the mailbox on the right, under Settings.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 16, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                      SizedBox(
                        width: 72,
                        child: _SpinButton(
                          clock: _drift,
                          ready: widget.progress.canSpin(DateTime.now()),
                          daysLeft: widget.progress.daysToNextSpin(DateTime.now()),
                          onPressed: () {
                            widget.onTap();
                            showLuckySpin(context, progress: widget.progress, onWin: widget.onSpinWin);
                          },
                        ),
                      ),
                      if (widget.online.available || widget.online.mail.isNotEmpty)
                        GlassIconButton(
                          icon: Icons.mail_rounded,
                          tooltip: 'Mailbox',
                          onPressed: () {
                            widget.onTap();
                            showMailbox(context, online: widget.online, onTap: widget.onTap);
                          },
                        ),
                      ],
                    ),
                  ),
                  const Spacer(flex: 2),
                  BubblopLogo(clock: _clock, sprites: widget.sprites),
                  const SizedBox(height: 14),
                  Text(
                    'DROP  •  MATCH  •  CHAIN',
                    style: PopType.of(
                      14,
                      900,
                      color: Colors.white,
                      spacing: 2.5,
                    ),
                  ),
                  if (widget.online.boost(DateTime.now()) case (final times, final ends)?) _NewsPill(
                      picture: const CoinIcon(size: 22),
                      text: '${times == 2 ? 'Double' : 'Triple'} level coins · ${_left(ends)}',
                    ),
                  if (widget.online.sale(DateTime.now()) case (final off, final ends)?)
                    _NewsPill(
                      picture: const Icon(Icons.local_offer_rounded, size: 20, color: Palette.buttonEnd),
                      text: '$off% off in the shop · ${_left(ends)}',
                      onTap: () {
                        widget.onTap();
                        showShop(context, progress: widget.progress);
                      },
                    ),
                  if (widget.online.updateReady)
                    _NewsPill(
                      picture: const Icon(Icons.system_update_rounded, size: 20, color: Palette.buttonEnd),
                      text: 'New version ready · Update',
                      onTap: () => Links.open(AppInfo.store!),
                    ),
                  const Spacer(flex: 3),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 44),
                    child: AnimatedBuilder(
                      animation: _clock,
                      // A gentle "breathing" invites the first tap.
                      builder: (context, child) => Transform.scale(
                        scale:
                            1 +
                            0.025 * math.sin(_clock.value * math.pi * 2 * 3),
                        child: child,
                      ),
                      child: _ShinyButton(
                        clock: _clock,
                        child: BigButton(
                          label: widget.progress.allCompleted
                              ? 'LEVELS'
                              : 'LEVEL ${widget.progress.currentLevel}',
                          icon: Icons.play_arrow_rounded,
                          height: 76,
                          onPressed: widget.onLevels,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Classic: the glass pill of the round buttons, as wide as Levels.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 44),
                    child: GlassPill(
                      label: 'Classic',
                      icon: Icons.all_inclusive_rounded,
                      wide: true,
                      onPressed: widget.onClassic,
                    ),
                  ),
                  if (settings.best > 0) ...[
                    const SizedBox(height: 12),
                    _BestLine(
                      best: settings.best,
                      bestLevel: settings.bestLevel,
                    ),
                  ],
                  const Spacer(flex: 2),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        SizedBox(
                          width: 84,
                          child: GlassIconButton(
                            icon: Icons.map_rounded,
                            picture: _ShapeFace(
                              shape: PieceShape.star,
                              color: PieceShape.star.signature,
                              clock: _clock,
                              seed: 1,
                            ),
                            tooltip: 'Levels',
                            label: 'Levels',
                            size: 52,
                            onPressed: widget.onMap,
                          ),
                        ),
                        SizedBox(
                          width: 84,
                          child: GlassIconButton(
                            icon: Icons.category_rounded,
                            // The shape in use, in its own colour.
                            picture: _ShapeFace(
                              shape: widget.progress.shape.shape,
                              color: widget.progress.shape.shape.signature,
                              clock: _clock,
                            ),
                            tooltip: 'Shapes',
                            label: 'Shapes',
                            size: 52,
                            onPressed: widget.onStyle,
                          ),
                        ),
                        SizedBox(
                          width: 84,
                          child: GlassIconButton(
                            icon: Icons.lightbulb_rounded,
                            picture: _ShapeFace(
                              shape: PieceShape.jelly,
                              color: PieceShape.jelly.signature,
                              clock: _clock,
                              seed: 5,
                              badge: '?',
                            ),
                            tooltip: 'How to play',
                            label: 'How to play',
                            size: 52,
                            onPressed: () {
                              widget.onTap();
                              widget.onHowToPlay();
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 14),
                    child: _Signature(),
                  ),
                ],
              ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The best Classic score (points, with a trophy), shown in the middle
/// under Classic, away from the coins at the top.
class _BestLine extends StatelessWidget {
  const _BestLine({required this.best, required this.bestLevel});
  final int best;
  final int bestLevel;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.emoji_events_rounded, size: 18, color: Colors.white),
        const SizedBox(width: 6),
        Text(
          'Best $best points',
          style: PopType.of(15, 900, color: Colors.white, numbers: true),
        ),
        if (bestLevel > 0) ...[
          const SizedBox(width: 8),
          Text(
            '· Lv $bestLevel',
            style: PopType.of(
              13,
              900,
              color: const Color(0xD9FFFFFF),
              numbers: true,
            ),
          ),
        ],
      ],
    );
  }
}

/// A streak of light sweeps across the button every few seconds.
class _ShinyButton extends StatelessWidget {
  const _ShinyButton({required this.clock, required this.child});
  final Animation<double> clock;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(38),
              child: AnimatedBuilder(
                animation: clock,
                builder: (context, _) {
                  // Sweeps during the first 30% of each half-cycle.
                  final t = (clock.value * 2) % 1 / 0.3;
                  if (t > 1) return const SizedBox.shrink();
                  final x = -1.6 + 3.2 * Curves.easeInOut.transform(t);
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(x - 0.5, -1),
                        end: Alignment(x + 0.5, 1),
                        colors: [
                          const Color(0x00FFFFFF),
                          Colors.white.withValues(alpha: 0.4 * Palette.shine),
                          const Color(0x00FFFFFF),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Glossy balls drifting slowly upward behind everything; bigger ones are
/// nearer (brighter and faster), and each sways a little.
class FloatingBalls extends StatelessWidget {
  const FloatingBalls({super.key, required this.clock, required this.sprites});
  final Animation<double> clock;
  final OrbSprites? sprites;

  // (x 0..1, start 0..1, size, colour, screens travelled per minute; whole
  // numbers so the loop is seamless)
  static const _balls = [
    (0.08, 0.10, 46.0, 0, 3),
    (0.88, 0.25, 38.0, 1, 3),
    (0.22, 0.55, 22.0, 2, 2),
    (0.70, 0.70, 28.0, 3, 2),
    (0.50, 0.92, 18.0, 4, 1),
    (0.95, 0.60, 16.0, 0, 1),
    (0.04, 0.80, 20.0, 3, 1),
    (0.36, 0.30, 14.0, 1, 1),
    (0.62, 0.05, 34.0, 2, 2),
    (0.80, 0.95, 50.0, 4, 3),
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) => AnimatedBuilder(
          animation: clock,
          builder: (context, _) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            return Stack(
              children: [
                for (final (x, start, size, color, speed) in _balls)
                  _ball(
                    w,
                    h,
                    x,
                    (start + clock.value * speed) % 1,
                    size,
                    color,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _ball(double w, double h, double x, double p, double size, int color) {
    final y = h + size - p * (h + size * 2);
    final sway = math.sin((p * 4 + x * 7) * math.pi) * 10;
    return Positioned(
      left: x * w - size / 2 + sway,
      top: y,
      child: Opacity(
        opacity: (0.25 + size / 80).clamp(0.0, 0.85),
        child: OrbIcon(sprites: sprites, color: color, size: size),
      ),
    );
  }
}

/// The maker's name, barely there: thin white letters that surface one by
/// one, linger faintly, then dissolve. Easy to miss; there if you look.
/// It plays as soon as the app opens, and again on each return home.
class _Signature extends StatefulWidget {
  const _Signature();

  @override
  State<_Signature> createState() => _SignatureState();
}

class _SignatureState extends State<_Signature>
    with SingleTickerProviderStateMixin {
  static const _word = 'elishakov';
  static const _total = 4400.0;

  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _total.round()),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final ms = _controller.value * _total;
          // Everything fades out together at the end.
          final out =
              1 -
              Curves.easeInOut.transform(((ms - 3000) / 1200).clamp(0.0, 1.0));
          if (out <= 0) return const SizedBox(height: 16);
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < _word.length; i++)
                Opacity(
                  // From the first frame, letter by letter, 90 ms apart, each easing in
                  // over 600 ms.
                  opacity:
                      0.28 *
                      out *
                      Curves.easeOut.transform(
                        ((ms - 100 - i * 90) / 600).clamp(0.0, 1.0),
                      ),
                  child: Text(
                    _word[i],
                    style: PopType.of(12, 600, color: Colors.white, spacing: 3),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// "Bubblop" in chunky letters, one ball colour each, bouncing in turn, with
/// balls bobbing around it.
class BubblopLogo extends StatelessWidget {
  const BubblopLogo({super.key, required this.clock, required this.sprites});

  final Animation<double> clock;
  final OrbSprites? sprites;

  static const _letters = ['B', 'u', 'b', 'b', 'l', 'o', 'p'];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: clock,
      builder: (context, _) {
        final t = clock.value * math.pi * 2;
        return SizedBox(
          height: 190,
          width: 340,
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (final (x, y, size, color, phase) in const [
                (-140.0, -60.0, 34.0, 1, 0.0),
                (135.0, -70.0, 26.0, 3, 1.3),
                (-125.0, 60.0, 24.0, 2, 2.1),
                (140.0, 55.0, 36.0, 0, 3.4),
                (0.0, -88.0, 20.0, 4, 4.4),
              ])
                Transform.translate(
                  offset: Offset(x, y + math.sin(t * 2 + phase) * 6),
                  child: OrbIcon(sprites: sprites, color: color, size: size),
                ),
              // Scales the word down to fit narrow screens instead of overflowing.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < _letters.length; i++)
                        Transform.translate(
                          offset: Offset(
                            0,
                            -math.max(0, math.sin(t * 2 - i * 0.55)) * 10,
                          ),
                          child: Transform.rotate(
                            angle: (i.isEven ? -1 : 1) * 0.05,
                            child: _Letter(
                              _letters[i],
                              Palette.balls[i % Palette.balls.length],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Letter extends StatelessWidget {
  const _Letter(this.letter, this.color);
  final String letter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const size = 68.0;
    return Stack(
      children: [
        // Soft drop shadow, chunky white outline, then the coloured face.
        Transform.translate(
          offset: const Offset(0, 5),
          child: Text(
            letter,
            style: PopType.of(size, 1000, color: const Color(0x403A2D9E)),
          ),
        ),
        Text(
          letter,
          style: PopType.of(
            size,
            1000,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 11
              ..strokeJoin = StrokeJoin.round
              ..color = Colors.white,
          ),
        ),
        Text(letter, style: PopType.of(size, 1000, color: color)),
      ],
    );
  }
}

/// A home-screen icon: a piece in [color] with a face that blinks now and
/// then, and an optional [badge] ("?").
class _ShapeFace extends StatelessWidget {
  const _ShapeFace({
    required this.shape,
    required this.color,
    required this.clock,
    this.seed = 3,
    this.badge,
  });
  final PieceShape shape;
  final Color color;
  final Animation<double> clock;

  /// Blinks at its own moment, so the icons don't blink together.
  final int seed;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    const size = 36.0;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          GlossyBall(color: color, size: size, shape: shape),
          AnimatedBuilder(
            animation: clock,
            builder: (context, _) => CustomPaint(
              size: const Size.square(size),
              painter: _FacePainter(shape, clock.value, seed),
            ),
          ),
          if (badge != null)
            Positioned(
              right: -7,
              top: -7,
              child: Container(
                width: 16,
                height: 16,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 1.5),
                ),
                child: Text(
                  badge!,
                  style: PopType.of(11, 1000, color: Palette.accent),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.shape, this.t, this.seed);
  final PieceShape shape;
  final double t;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    paintFace(
      canvas,
      size.center(Offset.zero),
      size.width / 2,
      Mood.idle,
      shape: shape,
      time: t * 6,
      seed: seed,
    );
  }

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.t != t || old.shape != shape || old.seed != seed;
}

/// Ranks, in the top right corner: a gold trophy and your character.
class _RanksButton extends StatelessWidget {
  const _RanksButton({required this.avatar, required this.onPressed});
  final String avatar;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Ranks',
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          height: 44,
          padding: const EdgeInsets.fromLTRB(4, 0, 12, 0),
          decoration: glass(22),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlayerAvatar(avatar: avatar, size: 40),
              const SizedBox(width: 4),
              const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD45C), size: 24),
              const SizedBox(width: 3),
              Text('Ranks', style: PopType.of(15, 1000, color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The weekly lucky wheel on the home screen: it turns slowly and shines
/// while a spin is ready, and says how many days are left when it isn't.
class _SpinButton extends StatelessWidget {
  const _SpinButton({required this.clock, required this.ready, required this.daysLeft, required this.onPressed});
  final Animation<double> clock;
  final bool ready;
  final int daysLeft;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: ready ? 'Lucky spin, ready' : 'Lucky spin in $daysLeft days',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 52,
              child: AnimatedBuilder(
                animation: clock,
                builder: (context, _) {
                  final t = clock.value * 60; // seconds
                  return Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      if (ready)
                        OverflowBox(
                          maxWidth: 76,
                          maxHeight: 76,
                          child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            // A gradient: far cheaper than a blur drawn again every frame.
                            gradient: RadialGradient(
                              colors: [
                                const Color(0xFFFFD45C).withValues(alpha: 0.7 + 0.3 * math.sin(t * 4)),
                                const Color(0x00FFD45C),
                              ],
                              stops: const [0.68, 1],
                            ),
                        ),
                          ),
                        ),
                      Transform.rotate(
                        angle: ready ? t * 0.9 : 0,
                        child: CustomPaint(size: const Size.square(52), painter: WheelPainter(lights: t, small: true)),
                      ),
                      // The pointer.
                      Positioned(top: -5, child: CustomPaint(size: const Size(14, 14), painter: PointerPainter())),
                      if (ready)
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: Palette.danger,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                ready ? 'Spin!' : (daysLeft == 1 ? '1 day' : '$daysLeft days'),
                maxLines: 1,
                style: PopType.of(13, 800, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gives [child] at least [height] to lay out in, and shrinks it to fit a
/// shorter screen, so no button falls off the bottom.
class _FitHeight extends StatelessWidget {
  const _FitHeight({required this.height, required this.child});
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          if (box.maxHeight >= height) return child;
          return FittedBox(
            child: SizedBox(width: box.maxWidth * height / box.maxHeight, height: height, child: child),
          );
        },
      );
}

String _left(DateTime ends) {
  final hours = (ends.difference(DateTime.now()).inMinutes / 60).ceil();
  return hours > 48 ? '${(hours / 24).ceil()} days left' : '$hours h left';
}

/// A white line of news under the logo: double coins, a sale, a new version.
class _NewsPill extends StatelessWidget {
  const _NewsPill({required this.picture, required this.text, this.onTap});
  final Widget picture;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            padding: const EdgeInsets.fromLTRB(9, 6, 14, 6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [picture, const SizedBox(width: 6), Text(text, style: PopType.of(14, 1000, color: const Color(0xFF26285A)))],
              ),
            ),
          ),
        ),
      );
}

/// Last week's leaderboard prize: your place and the coins it won.
Future<void> showWeeklyPrize(BuildContext context, {required int rank, required int coins}) => showDialog<void>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.45),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          width: 320,
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          decoration: BoxDecoration(
            color: Palette.card,
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.emoji_events_rounded, size: 64, color: rank <= 3 ? Palette.gold : Palette.accent),
              Text('LAST WEEK', style: PopType.panelTitle),
              Text('You came #$rank!', style: PopType.of(30, 1000, color: Palette.accent)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CoinIcon(size: 30),
                  const SizedBox(width: 6),
                  Text('+$coins', style: PopType.of(26, 1000, numbers: true)),
                ],
              ),
              const SizedBox(height: 16),
              BigButton(label: 'Collect', icon: Icons.check_rounded, onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
