import 'dart:math' as math;
import 'dart:ui' show FragmentProgram;

import 'package:flame/components.dart' show Vector2;
import 'package:flame/game.dart' show FlameGame;
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:pop_core/pop_core.dart';

import '../render/background.dart';
import '../render/celebrations.dart';
import '../render/effects.dart';
import '../progress/achievements.dart';
import '../progress/power_ups.dart';
import '../progress/cosmetics.dart' show PieceShape;
import '../progress/progress.dart';
import '../render/orb_sprites.dart';
import '../render/piece_shapes.dart';
import '../services/haptics.dart';
import '../services/settings.dart';
import '../services/sfx.dart';
import 'board_component.dart';
import 'board_layout.dart';
import 'board_scene.dart';
import 'dev_options.dart';
import 'frame_bench.dart';
import 'hud_state.dart';
import 'palette.dart';
import 'phase_queue.dart';
import 'session_stats.dart';
import 'timings.dart';
import 'tutorial.dart';

/// Connects the rules ([Game]) to the screen. Input goes straight to the
/// rules; the resulting events are queued as animation phases, which also
/// trigger effects, sound and vibration.
///
/// The Flame canvas covers the whole screen (background, board, effects);
/// the Flutter HUD sits on top and tells the game where the board goes via
/// [setBoardArea].
///
/// A round is either Endless or a campaign [level]: then a [LevelTracker]
/// follows its goals, and the round ends as a win the moment they are met.
class PopGame extends FlameGame {
  PopGame({
    required this.settings,
    required this.progress,
    required this.sfx,
    required this.haptics,
    this._config = const RulesConfig(),
  }) {
    _startRound(tutorial: false);
    _style = (progress.balls, progress.shape, progress.sky);
    progress.addListener(_progressChanged);
  }

  final Settings settings;
  final Progress progress;
  final Sfx sfx;
  final Haptics haptics;

  RulesConfig _config;
  RulesConfig get config => _config;

  late Game rules;
  late BoardScene scene;
  final phases = PhaseQueue();
  final stats = SessionStats();
  final hud = ValueNotifier(const HudState());
  final effects = Effects();
  final background = SkyBackground();

  BoardLayout? layout;
  OrbSprites? sprites;
  FragmentProgram? _orbProgram;
  bool _programLoaded = false;
  Rect? _boardArea;

  /// Column the player is aiming at, or null when not touching.
  int? aimColumn;

  /// Board border pulse on pops, stronger with chain length (0–1).
  double boardLight = 0;
  Color boardLightColor = Palette.balls[3];

  /// Screen shake for big chains: amplitude in pixels, decays quickly.
  double shake = 0;

  /// Seconds since start; drives idle animation.
  double time = 0;

  /// The next drop is the bomb ([toggleBomb]).
  bool bombArmed = false;

  /// Balls popped (or blasted) this round towards the next bomb.
  int _charge = 0;

  /// The armed bomb is a bought one (a power-up), not the charged one: it
  /// leaves the charge alone and uses up one from the stock.
  bool _stockBomb = false;

  /// The armed bomb is a bought one.
  bool get stockBombArmed => bombArmed && _stockBomb;

  /// A power-up or undo was used this round (a win without is "clean").
  bool _usedHelp = false;

  // --- Fever ------------------------------------------------------------------

  /// Chains fill the Fever meter (0–1). Full: points are doubled for the
  /// next [feverLength] drops.
  double _fever = 0;

  /// Points are doubled right now.
  bool get inFever => _feverDrops > 0;

  /// Starts Fever now (the Fever boost power-up).
  void _startFever() {
    _fever = 0;
    _feverDrops = feverLength;
    rules.pointsMultiplier = 2;
    _roundAchievements.addAll(progress.recordPlay(fever: true));
    _banner('FEVER! ×2 points');
    sfx.levelUp();
    haptics.big();
  }
  int _feverDrops = 0;
  static const feverLength = 6;

  /// How much one chain of [steps] steps fills the meter.
  static double feverFill(int steps) => steps < 2 ? 0 : 0.34 * (steps - 1);

  // --- Special balls ---------------------------------------------------------

  /// Earned this round and used from the power-up bar: a ×3 chain earns a
  /// rainbow ball (pops every ball of the next colour), popping 6 or more at
  /// once earns a lightning ball (pops the bottom row).
  int freeRainbow = 0;
  int freeLightning = 0;

  /// Uses an earned rainbow ([lightning] false) or lightning ball.
  bool useSpecial({required bool lightning}) {
    if (rules.isOver || _levelWon || (lightning ? freeLightning : freeRainbow) <= 0) {
      sfx.deny();
      haptics.deny();
      return false;
    }
    if (!phases.isIdle) phases.speed = Timings.fastForward;
    final before = _capture(usedSpecial: lightning ? 'lightning' : 'rainbow');
    final result = lightning ? rules.lightning() : rules.rainbowPop();
    if (!result.accepted) {
      sfx.deny();
      haptics.deny();
      _banner(lightning ? 'No balls in the bottom row!' : 'No balls of that colour!');
      return false;
    }
    _remember(before);
    if (lightning) {
      freeLightning--;
    } else {
      freeRainbow--;
    }
    sfx.praise();
    haptics.big();
    for (final step in result.events.whereType<ChainStep>()) {
      _charge = math.min(popsPerBomb, _charge + step.orbsPopped + step.orbsBlasted);
    }
    _playOut(result);
    return true;
  }

  /// The power-ups that make sense in this round: Freeze needs rising rows,
  /// +5 drops a drop limit.
  ///
  /// Bomb and Rainbow pop are always shown (a "+" opens the shop); the
  /// others only when the player has some, so the bar stays short.
  List<PowerUp> get powerUpsHere => [
        PowerUp.bomb,
        PowerUp.rainbow,
        for (final p in [PowerUp.lightning, PowerUp.swap, PowerUp.fever, PowerUp.freeze, PowerUp.drops])
          if (progress.stock(p) > 0 && canUse(p, ignoreOver: true)) p,
      ];

  /// Balls to pop to charge the bomb at the top.
  static const popsPerBomb = 30;

  /// The bomb is charged and can be used.
  bool get bombReady => _charge >= popsPerBomb;

  /// Seconds of cheering left after a chain: the balls look happy and hop.
  double cheer = 0;

  /// The round was lost: the balls look sad until the next one.
  bool sad = false;

  /// In Classic, every this-many rising rows brings a bomb.
  static const classicBombEvery = 5;

  /// Where the previous chain step burst, for the sparkle trail.
  Offset? _lastStepCenter;

  /// Praise for the move being animated: shown at chain step [_praiseStep].
  int _praiseStep = 0;
  String? _praiseText;

  /// Shell cracks make one sound per chain step, not one per shell:
  /// [_stepToken] counts chain steps; [_crackSoundToken] remembers which
  /// step last played the crack sound.
  int _stepToken = 0;
  int _crackSoundToken = -1;

  TutorialStep _tutorial = TutorialStep.off;
  double _hintTimer = 0;

  /// The campaign level being played, or null in Endless.
  LevelDef? level;
  LevelTracker? _tracker;

  /// The goals were met: input stops while the winning move plays out.
  bool _levelWon = false;

  /// Achievements unlocked this round, shown on the results card.
  final _roundAchievements = <Achievement>[];

  /// The ball set and sky the sprites and background were drawn with.
  late (Object, Object, Object) _style;

  // POP_BENCH only: auto-play and frame timing (see dev_options.dart).
  FrameBench? _bench;
  double _benchTime = 0;
  double _benchNextDrop = 0;

  @override
  Color backgroundColor() => Palette.skyTop;

  @override
  Future<void> onLoad() async {
    _orbProgram = await OrbSprites.loadProgram();
    _programLoaded = true;
    _relayout(force: true);
    add(BoardComponent(this));
    if (DevOptions.isBench) _bench = FrameBench()..start();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    background.resize(Size(size.x, size.y));
    _relayout();
  }

  /// The light or dark mode the sky was last painted in.
  bool _dark = Palette.dark;

  /// A new ball set, shape or sky was chosen: restyle the palette, rebake
  /// the balls and repaint the sky.
  void _progressChanged() {
    final style = (progress.balls, progress.shape, progress.sky);
    if (style == _style) return;
    _style = style;
    Palette.apply(balls: progress.balls, shape: progress.shape, sky: progress.sky);
    background.restyle();
    _relayout(force: true);
  }

  @override
  void onRemove() {
    progress.removeListener(_progressChanged);
    sprites?.dispose();
    background.dispose();
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    cheer = math.max(0, cheer - dt);
    if (Palette.dark != _dark) {
      _dark = Palette.dark;
      background.restyle();
    }
    background.update(dt);
    phases.update(dt);
    final scaled = dt * phases.speed;
    scene.update(scaled);
    effects.update(scaled);
    _twinkle(dt);
    boardLight = math.max(0, boardLight - scaled * 1.8);
    shake = math.max(0, shake - scaled * 30);
    _updateTutorial(dt);
    if (_bench != null) _benchStep(dt);
  }

  double _twinkleIn = 0;
  final _twinkleRandom = math.Random();

  /// Shaped pieces (not the plain ball) catch the light: every so often a
  /// little glint twinkles on one of them, so they look extra special.
  void _twinkle(double dt) {
    final layout = this.layout;
    if (layout == null || Palette.shape == PieceShape.ball || DevOptions.isBench) return;
    _twinkleIn -= dt;
    if (_twinkleIn > 0) return;
    _twinkleIn = 0.28 + _twinkleRandom.nextDouble() * 0.3;
    final orbs = scene.orbs.where((o) => o.cell.isOrb).toList();
    if (orbs.isEmpty) return;
    final orb = orbs[_twinkleRandom.nextInt(orbs.length)];
    final c = layout.center(orb.col + orb.dx, orb.row + orb.dy);
    final side = _twinkleRandom.nextBool() ? -1.0 : 1.0;
    effects.star(c.translate(side * layout.cell * 0.28, -layout.cell * 0.3),
        size: 0.13 + _twinkleRandom.nextDouble() * 0.07, life: 0.6);
  }

  /// Called by the screen with the board slot's rectangle in canvas
  /// coordinates.
  void setBoardArea(Rect area) {
    if (area == _boardArea) return;
    _boardArea = area;
    _relayout();
  }

  /// X of a column's centre, relative to the board slot (for hint arrows).
  double? columnCenterInSlot(int column) {
    final layout = this.layout;
    final area = _boardArea;
    if (layout == null || area == null) return null;
    return layout.center(column.toDouble(), 0).dx - area.left;
  }

  /// Y of the board's top edge, relative to the board slot.
  double? boardTopInSlot() {
    final layout = this.layout;
    final area = _boardArea;
    if (layout == null || area == null) return null;
    return layout.rect.top - area.top;
  }

  /// Starts a fresh round: Endless, or the campaign [level] when given. The
  /// first round on a new install is the tutorial (level 1 plays on the
  /// tutorial board then).
  ///
  void restart({RulesConfig? config, bool? tutorial, LevelDef? level}) {
    if (config != null) {
      _config = config;
      _relayout(force: true);
    }
    phases.clear();
    effects.clear();
    final missionsChanged = (this.level == null) != (level == null);
    this.level = level;
    // A level has a mission bar under the header; Classic doesn't.
    if (missionsChanged) _relayout();
    final firstTime = !settings.tutorialDone;
    _startRound(tutorial: tutorial ?? (firstTime && (level == null || level.number == 1)));
  }

  /// [x] is relative to the board slot.
  void aimAt(double x) {
    final layout = this.layout;
    if (rules.isOver || _levelWon || layout == null) return;
    aimColumn = layout.columnAt(x + (_boardArea?.left ?? 0));
  }

  void cancelAim() => aimColumn = null;

  /// Drops at the aimed column. A tap passes where it lifted ([x], relative
  /// to the board slot): the gesture arena may have cancelled the aim just
  /// before (a press held over 0.1 s cancels the unused drag on release).
  void releaseAim([double? x]) {
    if (x != null) aimAt(x);
    final column = aimColumn;
    aimColumn = null;
    if (column != null) dropAt(column);
  }

  /// Makes the next drop a bomb, or puts the bomb back. Needs a bomb in the
  /// supply and a round in play.
  void toggleBomb() {
    if (rules.isOver || _levelWon) return;
    // Not charged yet, but a bought bomb is there: use that one.
    if (!bombArmed && !bombReady && progress.stock(PowerUp.bomb) > 0) {
      usePowerUp(PowerUp.bomb);
      return;
    }
    if (!bombArmed && !bombReady) {
      sfx.deny();
      haptics.deny();
      _banner('Pop ${popsPerBomb - _charge} more!');
      return;
    }
    bombArmed = !bombArmed;
    if (!bombArmed) _stockBomb = false;
    sfx.tap();
    haptics.tap();
    _publishRulesState();
  }

  void dropAt(int column) {
    if (_levelWon) return;
    if (!phases.isIdle) phases.speed = Timings.fastForward;
    final bomb = bombArmed && (bombReady || _stockBomb);
    final before = _capture(usedPowerUp: bomb && _stockBomb ? PowerUp.bomb : null);
    final result = bomb ? rules.dropBomb(column) : rules.drop(column);
    if (result.accepted) _remember(before);
    final wasReady = bombReady;
    if (bomb && result.accepted) {
      bombArmed = false;
      if (_stockBomb) {
        _stockBomb = false;
        progress.usePowerUp(PowerUp.bomb);
      } else {
        _charge = 0;
      }
    }
    if (result.accepted) {
      // Every popped (or blasted) ball charges the bomb.
      for (final step in result.events.whereType<ChainStep>()) {
        _charge = math.min(popsPerBomb, _charge + step.orbsPopped + step.orbsBlasted);
      }
    }
    final charged = !wasReady && bombReady;
    if (result.accepted && _feverDrops > 0) {
      _feverDrops--;
      if (_feverDrops == 0) rules.pointsMultiplier = 1;
    }
    if (!result.accepted) {
      if (!rules.isOver) {
        scene.shake(column);
        sfx.deny();
        haptics.deny();
      }
      return;
    }
    _playOut(result, charged: charged);
  }

  /// Records an accepted move (a drop, a bomb or a power-up), checks the
  /// level's goals and queues its animation.
  void _playOut(MoveResult result, {bool charged = false}) {
    stats.recordMove(result);
    final chain = result.events.whereType<ChainStep>().where((s) => s.groups.isNotEmpty).length;
    final chainAchievement = progress.recordChain(chain);
    if (chainAchievement != null) _roundAchievements.add(chainAchievement);
    // Fever: chains fill the meter; full, the next drops score double.
    var feverStarted = false;
    if (_feverDrops == 0 && chain >= 2) {
      _fever += feverFill(chain);
      if (_fever >= 1) {
        _fever = 0;
        _feverDrops = feverLength;
        rules.pointsMultiplier = 2;
        feverStarted = true;
      }
    }
    // Special balls for big moves.
    final groups = result.events.whereType<ChainStep>().expand((s) => s.groups);
    final biggest = groups.isEmpty ? 0 : groups.map((g) => g.cells.length).reduce(math.max);
    final earnedRainbow = chain >= 3;
    final earnedLightning = biggest >= 6;
    if (earnedRainbow) freeRainbow++;
    if (earnedLightning) freeLightning++;
    final poppedBalls = result.events.whereType<ChainStep>().fold(0, (n, s) => n + s.orbsPopped + s.orbsBlasted);
    _roundAchievements.addAll(progress.recordPlay(popped: poppedBalls, bigChain: chain >= 3, fever: feverStarted));
    final tracker = _tracker;
    tracker?.record(result);
    final won = tracker != null && tracker.complete;
    if (won) {
      // The goals are met: this move plays out, then the level is won (even
      // if the same move also ended the round).
      _levelWon = true;
      aimColumn = null;
    }
    if (rules.isOver && !won) {
      final summary = stats.finishRound(score: rules.score, moves: rules.moves);
      debugPrint(
        'Round over score ${summary.score}, moves ${summary.moves}, '
        'best chain ${summary.longestChain}',
      );
    }

    _choosePraise(result);
    for (final event in result.events) {
      phases.addAll(scene.phasesFor(event));
    }
    final popped = result.events.any((e) => e is ChainStep);
    phases.addAll([
      Phase(
        0,
        onStart: () {
          _afterMove(popped);
          if (charged) {
            _banner('Bomb ready!');
            sfx.praise();
            haptics.big();
          }
          if (feverStarted) {
            _banner('FEVER! ×2 points');
            sfx.levelUp();
            haptics.big();
          } else if (earnedRainbow || earnedLightning) {
            _banner(earnedRainbow ? 'Rainbow ball!' : 'Lightning ball!');
            sfx.praise();
          }
          // The button fills as the pops play out.
          hud.value = hud.value.copyWith(bombCharge: _charge / popsPerBomb);
        },
      ),
    ]);
    if (won) phases.addAll([Phase(Timings.levelWinDelay, onEnd: _levelComplete)]);
    _publishRulesState();
  }

  // --- Undo ------------------------------------------------------------------

  /// Coins for an undo after the round's free one.
  static const undoPrice = 25;

  /// The most moves that can be taken back in a row.
  static const maxUndo = 30;

  /// The round before each move, newest last.
  final _history = <_Saved>[];

  /// The round's first undo costs nothing.
  bool _freeUndo = true;

  /// Something can be taken back: a move was made and the level isn't won.
  bool get canUndo => _history.isNotEmpty && !_levelWon;

  /// What the next undo costs: 0 for the round's free one.
  int get undoCost => _freeUndo ? 0 : undoPrice;

  _Saved _capture({PowerUp? usedPowerUp, String? usedSpecial}) {
    final t = _tracker;
    return _Saved(
      rules.snapshot(),
      fever: (_fever, _feverDrops, rules.pointsMultiplier),
      specials: (freeRainbow, freeLightning),
      charge: _charge,
      tracker: t == null ? null : (t.score, t.popped, t.bestChain, t.cracked, t.blasted),
      usedPowerUp: usedPowerUp,
    );
  }

  void _remember(_Saved before) {
    _history.add(before);
    if (_history.length > maxUndo) _history.removeAt(0);
  }

  /// Takes back the last move: the board, score, goals, drops and the
  /// balls to come go back to just before it, and a power-up it used is
  /// given back. The round's first undo is free, then each costs
  /// [undoPrice] coins. Also works right after losing. Returns false (and
  /// changes nothing) when there is nothing to undo or not enough coins.
  bool undo() {
    if (!canUndo) {
      sfx.deny();
      haptics.deny();
      return false;
    }
    if (!_freeUndo && !progress.spend(undoPrice)) {
      sfx.deny();
      haptics.deny();
      _banner('Need $undoPrice coins');
      return false;
    }
    _freeUndo = false;
    _usedHelp = true;
    final saved = _history.removeLast();
    phases.clear();
    effects.clear();
    rules.restore(saved.game);
    _fever = saved.fever.$1;
    _feverDrops = saved.fever.$2;
    rules.pointsMultiplier = saved.fever.$3;
    freeRainbow = saved.specials.$1;
    freeLightning = saved.specials.$2;
    _charge = saved.charge;
    bombArmed = false;
    _stockBomb = false;
    final t = _tracker;
    final tracked = saved.tracker;
    if (t != null && tracked != null) {
      t
        ..score = tracked.$1
        ..popped = tracked.$2
        ..bestChain = tracked.$3
        ..cracked = tracked.$4
        ..blasted = tracked.$5;
    }
    final refund = saved.usedPowerUp;
    if (refund != null) progress.grantPowerUp(refund);
    sad = false;
    cheer = 0;
    aimColumn = null;
    scene.load(rules.board);
    hud.value = hud.value.copyWith(
      score: rules.score,
      isOver: false,
      goals: _goalViews(),
      bombCharge: _charge / popsPerBomb,
    );
    _publishRulesState();
    _banner('Undone!');
    sfx.tap();
    haptics.tap();
    return true;
  }

  /// A level round has been carried on once (with a rewarded video).
  bool _revived = false;

  /// A lost level that ran out of drops (with room left) can carry on, once.
  bool get canRevive => level != null && !_levelWon && !_revived && rules.canRevive;

  /// Carries on a level that ran out of drops, with [drops] more (the
  /// reward for watching a video).
  bool revive(int drops) {
    if (!canRevive || !rules.revive(drops)) return false;
    _revived = true;
    _usedHelp = true;
    sad = false;
    cheer = 0;
    aimColumn = null;
    hud.value = hud.value.copyWith(isOver: false, goals: _goalViews());
    _publishRulesState();
    _banner('+$drops drops!');
    sfx.praise();
    haptics.big();
    return true;
  }

  /// Whether [p] can be used right now (the player still needs to have one).
  bool canUse(PowerUp p, {bool ignoreOver = false}) {
    if (!ignoreOver && (rules.isOver || _levelWon)) return false;
    return switch (p) {
      PowerUp.bomb || PowerUp.rainbow || PowerUp.lightning || PowerUp.swap => true,
      PowerUp.freeze => rules.config.rowsRise,
      PowerUp.drops => rules.dropLimit != null,
      PowerUp.fever => !inFever,
    };
  }

  /// Uses one bought [p] from the stock. Returns false (and uses nothing)
  /// when there is none or it can't be used now.
  bool usePowerUp(PowerUp p) {
    if (progress.stock(p) <= 0 || !canUse(p)) {
      sfx.deny();
      haptics.deny();
      return false;
    }
    _usedHelp = true;
    switch (p) {
      case PowerUp.bomb:
        // Arms a bought bomb (tap it again, or the bomb button, to put it back).
        if (bombArmed && _stockBomb) {
          bombArmed = false;
          _stockBomb = false;
        } else {
          bombArmed = true;
          _stockBomb = true;
          _banner('Tap a column!');
        }
        sfx.tap();
        haptics.tap();
        _publishRulesState();
        return true;
      case PowerUp.rainbow || PowerUp.lightning:
        if (!phases.isIdle) phases.speed = Timings.fastForward;
        final before = _capture(usedPowerUp: p);
        final result = p == PowerUp.rainbow ? rules.rainbowPop() : rules.lightning();
        if (result.accepted) _remember(before);
        if (!result.accepted) {
          sfx.deny();
          haptics.deny();
          _banner(p == PowerUp.rainbow ? 'No balls of that colour!' : 'No balls in the bottom row!');
          return false;
        }
        progress.usePowerUp(p);
        sfx.praise();
        haptics.big();
        for (final step in result.events.whereType<ChainStep>()) {
          _charge = math.min(popsPerBomb, _charge + step.orbsPopped + step.orbsBlasted);
        }
        _playOut(result);
        return true;
      case PowerUp.freeze:
        if (!rules.freezeRows(PowerUp.freezeDrops)) return false;
        progress.usePowerUp(p);
        _banner('Rows frozen!');
        sfx.praise();
        haptics.big();
        _publishRulesState();
        return true;
      case PowerUp.swap:
        if (!rules.swapNext()) {
          sfx.deny();
          haptics.deny();
          _banner('Both balls are the same colour!');
          return false;
        }
        progress.usePowerUp(p);
        sfx.tap();
        haptics.tap();
        _publishRulesState();
        return true;
      case PowerUp.fever:
        progress.usePowerUp(p);
        _startFever();
        _publishRulesState();
        return true;
      case PowerUp.drops:
        if (!rules.addDrops(PowerUp.extraDrops)) return false;
        progress.usePowerUp(p);
        _banner('+${PowerUp.extraDrops} drops!');
        sfx.praise();
        haptics.big();
        _publishRulesState();
        return true;
    }
  }

  /// Praise words for big moments, shown as the last chain step bursts.
  void _choosePraise(MoveResult result) {
    final steps = result.events.whereType<ChainStep>().where((s) => s.groups.isNotEmpty).toList();
    _praiseText = null;
    _praiseStep = result.events.whereType<ChainStep>().length;
    if (steps.isEmpty) return;
    final biggest = steps.expand((s) => s.groups).map((g) => g.cells.length).reduce(math.max);
    _praiseText = switch (steps.length) {
      >= 5 => 'Incredible!',
      4 => 'Amazing!',
      3 => 'Great!',
      2 => 'Nice!',
      _ => biggest >= 6 ? 'Big pop!' : null,
    };
  }

  void _relayout({bool force = false}) {
    final area = _boardArea;
    if (area == null || area.isEmpty) return;
    final next = BoardLayout(area.size,
        columns: _config.columns, rows: _config.rows, offset: area.topLeft, missions: level != null, tools: true);
    final radius = next.ballRadius;
    if (_programLoaded && (force || sprites == null || (sprites!.radius - radius).abs() > 0.5)) {
      // Widgets may still paint the old images until they rebuild with the
      // new ones, so they are freed a little later.
      final old = sprites;
      if (old != null) Future.delayed(const Duration(seconds: 2), old.dispose);
      final ratio = DevOptions.pixelRatio;
      sprites = OrbSprites.bake(radius, ratio, _orbProgram, shape: Palette.shape, finish: Palette.finish);
      // New sprites: let the HUD redraw its ball icons with them.
      hud.value = hud.value.copyWith(spritesVersion: hud.value.spritesVersion + 1);
    }
    layout = next;
    effects.cell = next.cell;
  }

  void _startRound({required bool tutorial}) {
    final level = this.level;
    // A level always deals the same balls and rows (its fixed seed).
    final seed = level?.seed ?? DevOptions.seed ?? math.Random().nextInt(1 << 31);
    rules =
        DevOptions.demoGame(_config) ??
        (tutorial
            ? Tutorial.game(_config, seed)
            : level?.newGame(base: _config) ??
                  // Classic: a few bombs rise with the rows.
                  Game(
                    seed: seed,
                    config: _config.copyWith(bombEvery: classicBombEvery),
                  ));
    _tracker = level == null ? null : LevelTracker(level);
    _levelWon = false;
    _history.clear();
    _freeUndo = true;
    _revived = false;
    _roundAchievements.clear();
    scene = BoardScene(_config.columns, _config.rows)
      ..onPoints = (points) {
        if (points <= 0) return;
        final h = hud.value;
        hud.value = h.copyWith(score: h.score + points, gain: points, gainId: h.gainId + 1);
      }
      ..onBanner = _banner
      ..onGameOver = _gameOver
      ..onStepPopped = _stepEffects
      ..onCracked = _crackEffects
      ..onBlast = _blastEffects
      ..onLanded = _landEffects
      ..onRose = _roseEffects
      ..onLevelUp = (_) {
        sfx.levelUp();
        haptics.big();
      }
      ..levelUpText = (level == null ? (n) => 'Level $n!' : (_) => 'Speed up!')
      ..load(rules.board);
    aimColumn = null;
    bombArmed = false;
    _charge = 0;
    _stockBomb = false;
    _fever = 0;
    _feverDrops = 0;
    freeRainbow = 0;
    freeLightning = 0;
    _usedHelp = false;
    cheer = 0;
    sad = false;
    boardLight = 0;
    shake = 0;
    _lastStepCenter = null;
    _praiseText = null;
    stats.startRound(_config);
    _tutorial = tutorial && DevOptions.demo.isEmpty ? TutorialStep.drop : TutorialStep.off;
    hud.value = HudState(
      best: _shownBest,
      bestLevel: settings.bestLevel,
      bannerId: hud.value.bannerId,
      gainId: hud.value.gainId,
      spritesVersion: hud.value.spritesVersion,
      hint: _tutorial == TutorialStep.drop ? Tutorial.dropHint : null,
      hintColumn: _tutorial == TutorialStep.drop ? Tutorial.dropColumn : null,
      levelNumber: level?.number,
      goals: _goalViews(),
      bombCharge: _charge / popsPerBomb,
    );
    _publishRulesState();
  }

  List<GoalView> _goalViews() {
    final tracker = _tracker;
    if (tracker == null) return const [];
    return [for (final g in tracker.level.goals) GoalView(g, tracker.progress(g))];
  }

  /// The level's goals are met and the winning move has played: record the
  /// win (rewards are granted and saved right here) and celebrate.
  void _levelComplete() {
    final level = this.level;
    final tracker = _tracker;
    if (level == null || tracker == null) return;
    final stars = Campaign.starsFor(level.number, rules.moves);
    final clear = progress.completeLevel(level.number, score: tracker.score, stars: stars, clean: !_usedHelp);
    if (clear == null) return;
    _roundAchievements.addAll(clear.achievements);
    sfx.levelUp();
    haptics.big();
    _celebrate(big: clear.stars == 3);
    cheer = 3;
    bombArmed = false;
    hud.value = hud.value.copyWith(
      isOver: true,
      goals: _goalViews(),
      levelClear: clear,
      bombArmed: false,
      achievements: List.of(_roundAchievements),
      longestChain: tracker.bestChain,
      moves: rules.moves,
      clearHint: true,
    );
    _tutorial = TutorialStep.off;
  }

  /// Confetti behind the results card; fireworks too for a big win.
  void _celebrate({bool big = false}) {
    final area = _boardArea;
    if (area == null) return;
    celebrate(effects, area, Celebration.confetti, Palette.balls);
    if (big) celebrate(effects, area, Celebration.fireworks, Palette.balls);
  }

  void _banner(String text) {
    hud.value = hud.value.copyWith(banner: text, bannerId: hud.value.bannerId + 1);
  }

  void _gameOver() {
    // A won level shows its victory card instead.
    if (_levelWon) return;
    sad = true;
    bombArmed = false;
    // Show what happened: the board jolts as the round ends.
    shake = math.max(shake, (layout?.cell ?? 50) * 0.12);
    final last = stats.rounds.isEmpty ? null : stats.rounds.last;
    if (level != null) {
      // A lost level: nothing is recorded but the broken win streak.
      progress.recordLevelLoss();
      sfx.gameOver();
      hud.value = hud.value.copyWith(
        isOver: true,
        goals: _goalViews(),
        achievements: List.of(_roundAchievements),
        longestChain: last?.longestChain ?? 0,
        moves: last?.moves ?? rules.moves,
        clearHint: true,
      );
      _tutorial = TutorialStep.off;
      return;
    }
    final isBestLevel = settings.bestLevel > 0 && rules.level > settings.bestLevel;
    final isBest = settings.recordRound(rules.score, level: rules.level);
    progress.recordClassicScore(rules.score);
    if (isBest) {
      sfx.newBest();
      haptics.big();
      final best = progress.recordPersonalBest();
      if (best != null) _roundAchievements.add(best);
      _celebrate(big: true);
    } else {
      sfx.gameOver();
    }
    hud.value = hud.value.copyWith(
      isOver: true,
      best: settings.best,
      newBest: isBest,
      bestLevel: settings.bestLevel,
      newBestLevel: isBestLevel,
      achievements: List.of(_roundAchievements),
      longestChain: last?.longestChain ?? 0,
      moves: last?.moves ?? rules.moves,
      clearHint: true,
    );
    _tutorial = TutorialStep.off;
  }

  // --- Tutorial -----------------------------------------------------------

  void _afterMove(bool popped) {
    // Goal progress ticks up once the move has finished playing.
    if (_tracker != null) hud.value = hud.value.copyWith(goals: _goalViews());
    if (_tutorial == TutorialStep.drop) {
      if (popped) {
        // The key lesson is learned; don't force the tutorial again.
        settings.tutorialDone = true;
        _tutorial = TutorialStep.chain;
        _hintTimer = 4.5;
        hud.value = hud.value.copyWith(hint: Tutorial.chainHint, clearHint: false, hintColumn: -1);
      } else {
        hud.value = hud.value.copyWith(hint: Tutorial.retryHint);
      }
    }
  }

  void _updateTutorial(double dt) {
    switch (_tutorial) {
      case TutorialStep.chain:
        _hintTimer -= dt;
        if (_hintTimer <= 0) {
          _tutorial = TutorialStep.waitForRise;
          hud.value = hud.value.copyWith(clearHint: true);
        }
      case TutorialStep.waitForRise:
        if (!rules.isOver && rules.pressure <= 2 && phases.isIdle) {
          _tutorial = TutorialStep.rise;
          hud.value = hud.value.copyWith(hint: Tutorial.riseHint, hintColumn: -1);
        }
      default:
        break;
    }
  }

  void _finishTutorial() {
    _tutorial = TutorialStep.off;
    hud.value = hud.value.copyWith(clearHint: true);
  }

  // --- Effects, sound and vibration --------------------------------------

  Offset _at(CellPos p) => layout!.center(p.col.toDouble(), p.row.toDouble());

  /// Effects grow with group size and, more strongly, with chain step, so a
  /// 3-step chain feels clearly bigger than a single 4-match.
  void _stepEffects(ChainStep e) {
    final step = e.step;
    _stepToken++;
    sfx.pop(step, groups: e.groups.length);
    haptics.pop(step);
    if (layout == null) return;
    if (_bench != null) _bench!.pops++;
    var stepCenter = Offset.zero;
    var total = 0;
    for (final g in e.groups) {
      final n = g.cells.length;
      final color = Palette.balls[g.color];
      final intensity = ((1 + 0.22 * (n - 4)) * (1 + 0.45 * (step - 1))).clamp(1.0, 3.4);
      var sum = Offset.zero;
      for (final p in g.cells) {
        final at = _at(p);
        sum += at;
        // Restrained: a burst of light and a couple of confetti bits per
        // ball, growing with group size and chain step.
        effects
          ..flash(at, color, to: 0.55 + 0.05 * step)
          ..confetti(at, color, count: (0.5 + 1.2 * intensity).round(), power: intensity)
          // A twinkle of stars in the ball's own colour.
          ..star(at, size: 0.3, color: Color.lerp(color, const Color(0xFFFFFFFF), 0.4)!, life: 0.4)
          ..sparkles(at, count: 2, spread: 0.45, color: color);
        // Shaped pieces burst into their own little shapes too.
        final glyph = popGlyph(Palette.shape);
        if (glyph != null) effects.bits(at, color, glyph, count: (2 + 0.8 * intensity).round(), power: intensity);
      }
      final center = sum / n.toDouble();
      stepCenter += sum;
      total += n;
      // A big group gets a comic "POP!".
      if (n >= 6) effects.label(center.translate(0, -layout!.cell * 0.2), 'POP!', color, size: 0.55, life: 0.6);
      effects
        ..ring(center, color, to: 0.8 + 0.2 * math.sqrt(n) + 0.25 * (step - 1), width: 0.12 + 0.03 * step)
        ..sparkles(center, count: step, spread: 0.5 + 0.1 * math.sqrt(n), color: Palette.gold);
      boardLightColor = color;
    }
    stepCenter = stepCenter / total.toDouble();

    // Older step labels make way for the new ones.
    effects.fadeLabels();
    // Chain payoff: a sparkle trail from the previous burst to this one, and
    // a bouncy step badge where it happened.
    if (step > 1 && _lastStepCenter != null) {
      final color = Palette.balls[e.groups.first.color];
      effects
        ..trail(_lastStepCenter!, stepCenter, Palette.gold)
        ..label(
          stepCenter.translate(0, -layout!.cell * 0.45),
          '×$step',
          color,
          size: 0.5 + 0.07 * math.min(step, 5),
          life: 0.7,
          rise: 0.5,
        );
    }
    // The total also lands in the score panel; this small tag says where.
    effects.label(
      stepCenter.translate(0, layout!.cell * 0.25),
      '+${e.points}',
      Palette.ink,
      size: 0.32 + 0.02 * math.min(step, 5),
      life: 0.6,
      rise: 0.8,
    );
    _lastStepCenter = stepCenter;

    boardLight = math.min(1.0, 0.35 + 0.2 * (step - 1) + 0.05 * (total - 4));
    if (step >= 2) cheer = math.max(cheer, 1.2 + 0.3 * step);
    if (step >= 3) shake = math.min(5, 1.2 * (step - 2) + 1);

    if (step == _praiseStep && _praiseText != null) {
      _banner(_praiseText!);
      sfx.praise();
      _praiseText = null;
    }
  }

  /// A shell's bubble pops: droplets, a ring in the freed ball's colour.
  void _crackEffects(CellPos pos, Cell cell) {
    if (cell.kind != CellKind.shell) return;
    if (_crackSoundToken != _stepToken) {
      _crackSoundToken = _stepToken;
      sfx.crack();
    }
    if (layout == null) return;
    final at = _at(pos);
    effects
      ..puff(at, count: 8, spread: 0.55, size: 0.11, color: const Color(0xFFC7D0FF))
      ..ring(at, Palette.balls[cell.color], from: 0.3, to: 0.85, life: 0.32, width: 0.12)
      ..sparkles(at, count: 2, spread: 0.4, color: Palette.gold);
  }

  /// A bomb goes off: a hot flash, a shock ring, smoke and sparks, and the
  /// board jolts.
  void _blastEffects(Blast blast) {
    sfx.crack();
    sfx.pop(4);
    haptics.big();
    final layout = this.layout;
    if (layout == null) return;
    final at = _at(blast.center);
    const fire = Color(0xFFFF8A1A);
    effects
      ..flash(at, const Color(0xFFFFD45C), to: 1.7)
      ..ring(at, fire, from: 0.3, to: 1.9, life: 0.4, width: 0.2)
      ..puff(at, count: 10, spread: 1.2, size: 0.2, color: const Color(0xFFB9BDD6))
      ..confetti(at, fire, count: 10, power: 3)
      ..sparkles(at, count: 6, spread: 1.2, color: Palette.gold);
    for (final p in blast.cleared.keys) {
      final cell = blast.cleared[p]!;
      if (cell.color >= 0) effects.confetti(_at(p), Palette.balls[cell.color], count: 2, power: 2.4);
    }
    boardLight = 1;
    boardLightColor = fire;
    shake = math.max(shake, layout.cell * 0.09);
    // Everyone nearby is startled, then relieved.
    cheer = math.max(cheer, 1.0);
  }

  void _landEffects(int column, int row) {
    sfx.land();
    haptics.land();
    // A new move starts a new chain, so the trail has nothing to link back to.
    _lastStepCenter = null;
    if (layout == null) return;
    final at = layout!.center(column.toDouble(), row - 0.42);
    effects.puff(at, count: 4, spread: 0.25, size: 0.06, color: const Color(0xFFCBD3FF));
  }

  void _roseEffects() {
    sfx.rise();
    if (_tutorial == TutorialStep.rise) _finishTutorial();
  }

  /// Values the HUD can show immediately (they are not animated).
  void _publishRulesState() {
    hud.value = hud.value.copyWith(
      level: rules.level,
      queue: rules.queue,
      pressure: rules.pressure,
      pressureMax: rules.config.pressureInterval(rules.level),
      dropsLeft: rules.dropsLeft,
      best: _shownBest,
      bombArmed: bombArmed,
      fever: _fever,
      feverDrops: _feverDrops,
      freeRainbow: freeRainbow,
      freeLightning: freeLightning,
    );
  }

  /// The best shown under the score: this level's own best while playing a
  /// level (0 until it is first cleared), otherwise the Classic best.
  int get _shownBest {
    final level = this.level;
    return level == null ? settings.best : progress.bestScore(level.number) ?? 0;
  }

  // --- Benchmark (developer only) ----------------------------------------

  /// Plays fast for the benchmark: stack the current colour on a matching
  /// column top when possible (this produces frequent pops and chains).
  void _benchStep(double dt) {
    final bench = _bench!;
    _benchTime += dt;
    bench.peakEffects = math.max(bench.peakEffects, effects.activeCount);
    if (_benchTime >= DevOptions.benchSeconds) {
      bench.stop();
      debugPrint(bench.report());
      _bench = null;
      return;
    }
    if (_benchTime < _benchNextDrop || layout == null) return;
    _benchNextDrop = _benchTime + 0.2;
    if (rules.isOver) {
      restart(tutorial: false);
      return;
    }
    final board = rules.board;
    var choice = -1;
    var lowest = -1;
    for (var c = 0; c < _config.columns; c++) {
      if (!rules.canDrop(c)) continue;
      final h = board.height(c);
      final top = h > 0 ? board.at(c, h - 1) : null;
      if (top != null && top.isOrb && top.color == rules.currentColor) choice = c;
      if (lowest < 0 || h < board.height(lowest)) lowest = c;
    }
    final column = choice >= 0 ? choice : lowest;
    if (column >= 0) dropAt(column);
  }
}

/// The round as it was before one move, for undo.
class _Saved {
  _Saved(this.game,
      {required this.fever, required this.specials, required this.charge, required this.tracker, this.usedPowerUp});
  final GameSnapshot game;

  /// Fever meter, drops left and the points multiplier.
  final (double, int, int) fever;

  /// Earned rainbow and lightning balls.
  final (int, int) specials;
  final int charge;
  final (int, int, int, int, int)? tracker;

  /// A bought power-up the move used up, given back by undo.
  final PowerUp? usedPowerUp;
}
