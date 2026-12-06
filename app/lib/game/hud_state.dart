import 'package:pop_core/pop_core.dart';

import '../progress/achievements.dart';
import '../progress/progress.dart';

/// One level goal and how far the round has got towards it.
class GoalView {
  const GoalView(this.goal, this.progress);
  final LevelGoal goal;
  final int progress;
  bool get met => progress >= goal.target;
}

/// Everything the Flutter HUD shows, published by [PopGame].
class HudState {
  const HudState({
    this.score = 0,
    this.gain = 0,
    this.gainId = 0,
    this.best = 0,
    this.bestLevel = 0,
    this.level = 1,
    this.queue = const [],
    this.pressure = 0,
    this.pressureMax = 0,
    this.banner,
    this.bannerId = 0,
    this.isOver = false,
    this.longestChain = 0,
    this.moves = 0,
    this.spritesVersion = 0,
    this.hint,
    this.hintColumn,
    this.newBest = false,
    this.newBestLevel = false,
    this.bombCharge = 0,
    this.bombArmed = false,
    this.levelNumber,
    this.dropsLeft,
    this.goals = const [],
    this.levelClear,
    this.achievements = const [],
    this.fever = 0,
    this.feverDrops = 0,
    this.freeRainbow = 0,
    this.freeLightning = 0,
    this.daily = false,
  });

  /// Fever meter (0–1), and drops of double points left (0 = not in Fever).
  final double fever;
  final int feverDrops;

  /// Special balls earned this round.
  final int freeRainbow;
  final int freeLightning;

  /// Today's daily challenge, not a campaign level.
  final bool daily;

  /// Displayed score: grows as each chain step finishes animating.
  final int score;

  /// The latest points added to [score]; [gainId] changes with each gain.
  final int gain;
  final int gainId;
  final int best;

  /// The highest Classic level ever reached.
  final int bestLevel;
  final int level;

  /// Colour indices: current orb first.
  final List<int> queue;

  /// Drops left until the next row rises.
  final int pressure;
  final int pressureMax;

  /// Short announcement ("Board clear!"); [bannerId] changes each time.
  final String? banner;
  final int bannerId;

  /// True once the game-over moment has finished animating.
  final bool isOver;

  /// Round summary for the results panel.
  final int longestChain;
  final int moves;

  /// Bumped when orb sprites are rebaked, so HUD icons redraw.
  final int spritesVersion;

  /// Tutorial hint text, and the column it points at (if any).
  final String? hint;
  final int? hintColumn;

  /// True when the finished round set a new best score.
  final bool newBest;

  /// True when the finished Classic round reached a new highest level.
  final bool newBestLevel;

  /// How full the bomb button is (0–1); at 1 the bomb is ready.
  final double bombCharge;

  /// The next drop is a bomb.
  final bool bombArmed;

  /// The campaign level being played, or null in Endless.
  final int? levelNumber;
  bool get isLevel => levelNumber != null;

  /// Drops left on a level with a drop limit, otherwise null.
  final int? dropsLeft;

  /// The level's goals with their progress (empty in Endless).
  final List<GoalView> goals;

  /// Set when the level is won, once its victory moment has played. A level
  /// round that ends with [isOver] and no [levelClear] was lost.
  final LevelClear? levelClear;

  /// Achievements unlocked during this round, for the results card.
  final List<Achievement> achievements;

  HudState copyWith({
    int? score,
    int? gain,
    int? gainId,
    int? best,
    int? bestLevel,
    int? level,
    List<int>? queue,
    int? pressure,
    int? pressureMax,
    String? banner,
    int? bannerId,
    bool? isOver,
    int? longestChain,
    int? moves,
    int? spritesVersion,
    String? hint,
    int? hintColumn,
    bool clearHint = false,
    bool? newBest,
    bool? newBestLevel,
    double? bombCharge,
    bool? bombArmed,
    int? dropsLeft,
    List<GoalView>? goals,
    LevelClear? levelClear,
    List<Achievement>? achievements,
    double? fever,
    int? feverDrops,
    int? freeRainbow,
    int? freeLightning,
    bool? daily,
  }) {
    return HudState(
      score: score ?? this.score,
      gain: gain ?? this.gain,
      gainId: gainId ?? this.gainId,
      best: best ?? this.best,
      bestLevel: bestLevel ?? this.bestLevel,
      level: level ?? this.level,
      queue: queue ?? this.queue,
      pressure: pressure ?? this.pressure,
      pressureMax: pressureMax ?? this.pressureMax,
      banner: banner ?? this.banner,
      bannerId: bannerId ?? this.bannerId,
      isOver: isOver ?? this.isOver,
      longestChain: longestChain ?? this.longestChain,
      moves: moves ?? this.moves,
      spritesVersion: spritesVersion ?? this.spritesVersion,
      hint: clearHint ? null : hint ?? this.hint,
      hintColumn: clearHint ? null : hintColumn ?? this.hintColumn,
      newBest: newBest ?? this.newBest,
      newBestLevel: newBestLevel ?? this.newBestLevel,
      bombCharge: bombCharge ?? this.bombCharge,
      bombArmed: bombArmed ?? this.bombArmed,
      levelNumber: levelNumber,
      dropsLeft: dropsLeft ?? this.dropsLeft,
      goals: goals ?? this.goals,
      levelClear: levelClear ?? this.levelClear,
      achievements: achievements ?? this.achievements,
      fever: fever ?? this.fever,
      feverDrops: feverDrops ?? this.feverDrops,
      freeRainbow: freeRainbow ?? this.freeRainbow,
      freeLightning: freeLightning ?? this.freeLightning,
      daily: daily ?? this.daily,
    );
  }
}
