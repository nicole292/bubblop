import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:pop_core/pop_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'achievements.dart';
import 'medals.dart';
import 'cosmetics.dart';
import 'daily.dart';
import 'power_ups.dart';
import 'rewards.dart';

/// What finishing a level gave the player, for the victory card.
class LevelClear {
  const LevelClear({
    required this.level,
    required this.firstTime,
    required this.score,
    required this.bestScore,
    this.previousBest,
    required this.coins,
    required this.gift,
    this.giftContents,
    this.duplicateCosmetic = false,
    this.achievements = const [],
    this.stars = 1,
    this.starsBefore = 0,
  });

  final int level;

  /// Stars for this win (1–3), and the level's best before it (0 if new).
  final int stars;
  final int starsBefore;

  /// Only the first clear pays out; replays just update the best score.
  final bool firstTime;
  final int score;
  final int bestScore;

  /// The best score before this round (null on the first clear).
  final int? previousBest;

  /// A replay that beat the earlier best.
  bool get newBest => previousBest != null && score > previousBest!;

  /// Coins for the clear itself (0 on a replay).
  final int coins;
  final GiftKind gift;
  final GiftContents? giftContents;

  /// The gift's cosmetic was already owned, so it paid
  /// [LevelRewards.duplicateCosmeticCoins] extra coins instead.
  final bool duplicateCosmetic;

  /// Achievements this clear unlocked (their coins are already added).
  final List<Achievement> achievements;
}

/// The level campaign and collection, saved on the device like [Settings]:
/// levels completed (with best scores), coins, achievements, owned and
/// selected cosmetics. Every reward is granted and saved in the same call
/// that earns it, so nothing can be claimed twice.
class Progress extends ChangeNotifier {
  Progress._(this._prefs) {
    final prefs = _prefs;
    if (prefs == null) return;
    for (final entry in prefs.getStringList(_completedKey) ?? const <String>[]) {
      final parts = entry.split(':');
      final level = int.tryParse(parts.first);
      if (level != null) _best[level] = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    }
    _rewarded.addAll((prefs.getStringList(_rewardedKey) ?? const []).map(int.tryParse).whereType<int>());
    _skipped.addAll((prefs.getStringList(_skippedKey) ?? const []).map(int.tryParse).whereType<int>());
    _unlocked = math.max(prefs.getInt(_unlockedKey) ?? 1, _derivedUnlocked);
    _coins = prefs.getInt(_coinsKey) ?? 0;
    for (final entry in prefs.getStringList(_stockKey) ?? const <String>[]) {
      final [name, count] = entry.split(':');
      final p = PowerUp.values.where((p) => p.name == name).firstOrNull;
      final n = int.tryParse(count);
      if (p != null && n != null && n > 0) _stock[p] = n;
    }
    for (final name in prefs.getStringList(_achievementsKey) ?? const <String>[]) {
      final id = AchievementId.values.where((a) => a.name == name).firstOrNull;
      if (id != null) _achievements.add(id);
    }
    _owned.addAll(prefs.getStringList(_ownedKey) ?? const []);
    for (final entry in prefs.getStringList(_starsKey) ?? const <String>[]) {
      final [level, stars] = entry.split(':');
      final l = int.tryParse(level), n = int.tryParse(stars);
      if (l != null && n != null) _stars[l] = n.clamp(1, 3);
    }
    for (final entry in prefs.getStringList(_statsKey) ?? const <String>[]) {
      final [name, count] = entry.split(':');
      final m = Metric.values.where((m) => m.name == name).firstOrNull;
      final n = int.tryParse(count);
      if (m != null && n != null) _stats[m] = n;
    }
    _giftDay = prefs.getInt(_giftDayKey);
    _giftStreak = prefs.getInt(_giftStreakKey) ?? 0;
    _spinWeek = prefs.getInt(_spinWeekKey);
    _week = prefs.getInt(_weekKey) ?? 0;
    _weekPoints = prefs.getInt(_weekPointsKey) ?? 0;
    _streak = prefs.getInt(_streakKey) ?? 0;
    _medals.addAll(MedalCode.decode(prefs.getString(_medalsKey)));
    // A retired set gives back the coins it cost.
    var refunded = false;
    for (final (id, price) in Cosmetics.retired) {
      if (_owned.remove(id)) {
        _coins += price;
        refunded = true;
      }
    }
    _balls = Cosmetics.byId(prefs.getString(_ballsKey) ?? '') ?? Cosmetics.defaultBalls;
    _shape = Cosmetics.byId(prefs.getString(_shapeKey) ?? '') ?? Cosmetics.defaultShape;
    _sky = Cosmetics.byId(prefs.getString(_skyKey) ?? '') ?? Cosmetics.defaultSky;
    if (!owns(_balls) || _balls.kind != CosmeticKind.balls) _balls = Cosmetics.defaultBalls;
    if (!owns(_shape) || _shape.kind != CosmeticKind.shape) _shape = Cosmetics.defaultShape;
    if (!owns(_sky) || _sky.kind != CosmeticKind.sky) _sky = Cosmetics.defaultSky;
    if (refunded) _save();
  }

  static const _completedKey = 'progress.completed';
  static const _rewardedKey = 'progress.rewarded';
  static const _skippedKey = 'progress.skipped';
  static const _unlockedKey = 'progress.unlocked';
  static const _coinsKey = 'progress.coins';
  static const _stockKey = 'progress.stock';
  static const _achievementsKey = 'progress.achievements';
  static const _starsKey = 'progress.stars';
  static const _statsKey = 'progress.stats';
  static const _giftDayKey = 'daily.giftDay';
  static const _giftStreakKey = 'daily.giftStreak';
  static const _spinWeekKey = 'spin.week';
  static const _weekKey = 'board.week';
  static const _weekPointsKey = 'board.weekPoints';
  static const _streakKey = 'medals.streak';
  static const _medalsKey = 'medals.tiers';
  static const _ownedKey = 'style.owned';
  static const _ballsKey = 'style.balls';
  static const _shapeKey = 'style.shape';
  static const _skyKey = 'style.sky';

  final SharedPreferences? _prefs;

  /// How many times the usual coins a level pays right now (double coins,
  /// set on the studio's control page).
  int Function(DateTime now) coinBoost = (_) => 1;

  /// Percent off boosters, packs and level skips right now (a sale, set on
  /// the control page).
  int Function(DateTime now) sale = (_) => 0;

  /// What something costing [price] costs today.
  int priceNow(int price) => (price * (100 - sale(DateTime.now())) / 100).ceil();

  /// Loads saved progress. If storage is unavailable, the game still runs
  /// (progress lasts until the app closes).
  static Future<Progress> load() async {
    try {
      return Progress._(await SharedPreferences.getInstance());
    } catch (e) {
      debugPrint('Progress storage unavailable: $e');
      return Progress._(null);
    }
  }

  /// In-memory progress (tests and developer screenshot runs).
  factory Progress.memory() => Progress._(null);

  /// Reads progress back from [prefs] (tests check that it survives a
  /// restart this way).
  @visibleForTesting
  factory Progress.from(SharedPreferences prefs) => Progress._(prefs);

  final _best = <int, int>{};
  final _rewarded = <int>{};

  /// Levels passed with coins ([skipLevel]), not won yet.
  final _skipped = <int>{};
  int _unlocked = 1;
  int _coins = 0;
  final _stock = <PowerUp, int>{};
  final _achievements = <AchievementId>{};
  final _stars = <int, int>{};
  final _stats = <Metric, int>{};
  int? _giftDay;
  int _giftStreak = 0;
  int? _spinWeek;
  int _week = 0;
  int _weekPoints = 0;
  int _streak = 0;
  final _medals = <MedalKind, MedalTier>{};
  final _owned = <String>{};
  Cosmetic _balls = Cosmetics.defaultBalls;
  Cosmetic _shape = Cosmetics.defaultShape;
  Cosmetic _sky = Cosmetics.defaultSky;

  // --- Levels -------------------------------------------------------------

  int get _derivedUnlocked {
    var next = 1;
    while (_best.containsKey(next) || _skipped.contains(next)) {
      next++;
    }
    return math.min(next, Campaign.count);
  }

  /// The highest level that can be played. Levels unlock one at a time.
  int get unlockedLevel => _unlocked;
  bool isUnlocked(int level) => level >= 1 && level <= _unlocked;
  bool isCompleted(int level) => _best.containsKey(level);
  int get completedCount => _best.length;

  /// Passed with coins and not won yet. It can still be played for its
  /// stars, coins and gift.
  bool isSkipped(int level) => _skipped.contains(level);

  /// What skipping [level] costs: a few levels' worth of coins, growing
  /// with what levels pay.
  static int skipPrice(int level) => level <= 20
      ? 200
      : level <= 60
      ? 300
      : 400;

  /// The level a skip would pass, or null when there is nothing to skip
  /// (the last level can't be).
  int? get skippableLevel => allCompleted || currentLevel >= Campaign.count ? null : currentLevel;

  /// Pays to pass the current level and opens the next one. Returns the
  /// level skipped, or null (paying nothing) if it can't be.
  int? skipLevel() {
    final level = skippableLevel;
    if (level == null || _coins < priceNow(skipPrice(level))) return null;
    _coins -= priceNow(skipPrice(level));
    _skipped.add(level);
    _unlocked = math.max(_unlocked, _derivedUnlocked);
    _save();
    notifyListeners();
    return level;
  }

  /// The highest level shown on the map: levels come out of the clouds ten
  /// at a time.
  int get visibleLevels => math.min(Campaign.count, ((currentLevel - 1) ~/ 10 + 1) * 10);
  bool get allCompleted => completedCount >= Campaign.count;
  int? bestScore(int level) => _best[level];

  /// The level to offer next: the first one not yet completed.
  int get currentLevel => allCompleted ? Campaign.count : _derivedUnlocked;

  /// Records a won level. The first clear pays coins and its gift and
  /// unlocks the next level; replays only keep the best score. Ignored for
  /// levels that are not unlocked.
  ///
  /// [stars] (1–3) keeps the level's best; [clean] (no power-ups or undo)
  /// counts towards the "No help needed" award.
  LevelClear? completeLevel(int level, {required int score, int stars = 1, bool clean = false}) {
    if (!isUnlocked(level) || level > Campaign.count) return null;
    final firstTime = !_rewarded.contains(level);
    final previousBest = _best[level];
    _best[level] = math.max(_best[level] ?? 0, score);
    _skipped.remove(level);
    final starsBefore = _stars[level] ?? 0;
    _stars[level] = math.max(starsBefore, stars.clamp(1, 3));
    if (clean) _stats[Metric.cleanWins] = stat(Metric.cleanWins) + 1;
    _streak++;
    if (_streak > stat(Metric.winStreak)) _stats[Metric.winStreak] = _streak;
    addWeekPoints(score, DateTime.now());
    var coins = 0;
    var gift = GiftKind.none;
    GiftContents? contents;
    var duplicate = false;
    final achievements = <Achievement>[];
    if (firstTime) {
      _rewarded.add(level);
      final rewards = LevelRewards.forLevel(level);
      coins = rewards.coins * coinBoost(DateTime.now());
      gift = rewards.gift;
      contents = rewards.contents;
      _coins += coins;
      if (contents != null) {
        _coins += contents.coins;
        final cosmetic = contents.cosmetic;
        if (cosmetic != null) {
          if (owns(cosmetic)) {
            duplicate = true;
            _coins += LevelRewards.duplicateCosmeticCoins;
          } else {
            _owned.add(cosmetic.id);
          }
        }
      }
      _unlocked = math.max(_unlocked, math.min(level + 1, Campaign.count));
    }
    achievements.addAll(_checkAchievements());
    _save();
    notifyListeners();
    return LevelClear(
      level: level,
      firstTime: firstTime,
      score: score,
      bestScore: _best[level]!,
      previousBest: previousBest,
      coins: coins,
      gift: gift,
      giftContents: contents,
      duplicateCosmetic: duplicate,
      achievements: achievements,
      stars: _stars[level]!,
      starsBefore: starsBefore,
    );
  }

  /// Stars earned on [level] (0 when not completed).
  int starsOn(int level) => _stars[level] ?? 0;

  /// All stars earned.
  int get totalStars => _stars.values.fold(0, (a, b) => a + b);

  // --- Lifetime counts ------------------------------------------------------

  /// What [m] counts so far.
  int stat(Metric m) => switch (m) {
        Metric.levels => completedCount,
        Metric.stars => totalStars,
        Metric.perfects => _stars.values.where((s) => s == 3).length,
        Metric.collected => _owned.length,
        _ => _stats[m] ?? 0,
      };

  // --- Medals ----------------------------------------------------------------

  /// Levels won in a row right now (a lost level starts again from 0).
  int get winStreak => _streak;

  /// A level was lost: the win streak starts over.
  void recordLevelLoss() {
    if (_streak == 0) return;
    _streak = 0;
    _save();
    notifyListeners();
  }

  /// A Classic round scored [score] (keeps the best, for the medal).
  void recordClassicScore(int score) {
    if (score <= stat(Metric.classicBest)) return;
    _stats[Metric.classicBest] = score;
    _checkMedals();
    _save();
    notifyListeners();
  }

  /// Finished last week in the top 10 (the weekly prize was claimed).
  void recordWeeklyTop10() {
    _stats[Metric.weeklyTop10] = stat(Metric.weeklyTop10) + 1;
    _checkMedals();
    _save();
    notifyListeners();
  }

  /// The tier reached on each medal.
  MedalTier medal(MedalKind k) => _medals[k] ?? MedalTier.none;
  Map<MedalKind, MedalTier> get medals => {for (final k in MedalKind.values) k: medal(k)};

  /// Medal points (bronze 1 … diamond 4 each), for the Medals leaderboard.
  int get medalPoints => MedalCode.points(medals);

  /// Tells listeners (the medal toast) when a medal goes up a tier.
  final medalUps = ValueNotifier<MedalUp?>(null);

  /// Raises every medal whose next tier is reached, paying its coins.
  void _checkMedals() {
    for (final k in MedalKind.values) {
      final tier = k.tierFor(stat(k.metric));
      final had = medal(k);
      if (tier.index <= had.index) continue;
      for (var t = had.index + 1; t <= tier.index; t++) {
        _coins += MedalTier.values[t].coins;
      }
      _medals[k] = tier;
      medalUps.value = MedalUp(k, tier);
    }
  }

  /// Counts what one move did (balls popped, a ×3+ chain, Fever reached)
  /// and returns any awards it unlocked.
  List<Achievement> recordPlay({int popped = 0, bool bigChain = false, bool fever = false}) {
    if (popped <= 0 && !bigChain && !fever) return const [];
    if (popped > 0) _stats[Metric.popped] = stat(Metric.popped) + popped;
    if (bigChain) _stats[Metric.bigChains] = stat(Metric.bigChains) + 1;
    if (fever) _stats[Metric.fevers] = stat(Metric.fevers) + 1;
    final unlocked = _checkAchievements();
    _save();
    if (unlocked.isNotEmpty) notifyListeners();
    return unlocked;
  }

  /// Unlocks every counted award whose target is reached.
  List<Achievement> _checkAchievements() {
    _checkMedals();
    final unlocked = <Achievement>[];
    for (final a in Achievements.all) {
      final target = a.target;
      if (target == null || a.metric == Metric.event || stat(a.metric) < target) continue;
      final got = _unlockAchievement(a.id);
      if (got != null) unlocked.add(got);
    }
    return unlocked;
  }

  // --- Daily gift -------------------------------------------------------------

  /// Today's gift, or null when it was already opened today. The streak
  /// carries on when yesterday's was opened, otherwise it starts again.
  DailyGift? pendingGift(DateTime now) {
    final today = dayNumber(now);
    if (_giftDay == today) return null;
    final streak = _giftDay == today - 1 ? _giftStreak + 1 : 1;
    return DailyGift.forStreak(streak);
  }

  /// The gift streak, as it stands (days in a row opened).
  int get giftStreak => _giftStreak;

  /// Opens today's gift: pays it and returns it with any awards, or null if
  /// it was already opened.
  (DailyGift, List<Achievement>)? claimGift(DateTime now) {
    final gift = pendingGift(now);
    if (gift == null) return null;
    final today = dayNumber(now);
    _giftStreak = _giftDay == today - 1 ? _giftStreak + 1 : 1;
    _giftDay = today;
    _coins += gift.coins;
    final p = gift.powerUp;
    if (p != null) _stock[p] = (stock(p) + 1).clamp(0, PowerUp.maxStock);
    if (_giftStreak > stat(Metric.giftStreak)) _stats[Metric.giftStreak] = _giftStreak;
    final unlocked = _checkAchievements();
    _save();
    notifyListeners();
    return (gift, unlocked);
  }

  // --- This week's points (the weekly leaderboard) --------------------------

  /// Points scored in won levels this week; 0 again every Monday.
  int weekPoints(DateTime now) => _week == weekNumber(now) ? _weekPoints : 0;

  /// Adds a won level's points to this week's total.
  void addWeekPoints(int points, DateTime now) {
    final week = weekNumber(now);
    if (_week != week) {
      _week = week;
      _weekPoints = 0;
    }
    _weekPoints += math.max(0, points);
  }

  // --- Lucky spin -------------------------------------------------------------

  /// The wheel can be spun once a week (weeks start on Monday).
  bool canSpin(DateTime now) => _spinWeek != weekNumber(now);

  /// Days until next week's spin (1–7).
  int daysToNextSpin(DateTime now) => 7 - (dayNumber(now) + 3) % 7;

  /// Spins this week's wheel: returns the slot it lands on and what was
  /// given (already added), or null if this week's spin was used.
  (int, String)? spin(DateTime now, math.Random random) {
    if (!canSpin(now)) return null;
    _spinWeek = weekNumber(now);
    final slot = SpinPrize.pick(random);
    final prize = SpinPrize.wheel[slot];
    var given = prize.label;
    if (prize.shape) {
      final shape = unownedShape(owns, random);
      if (shape != null) {
        _owned.add(shape.id);
        given = 'New shape: ${shape.name}!';
      } else {
        _coins += SpinPrize.allShapesCoins;
        given = '${SpinPrize.allShapesCoins} coins';
      }
    }
    _coins += prize.coins;
    final p = prize.powerUp;
    if (p != null) _stock[p] = (stock(p) + prize.count).clamp(0, PowerUp.maxStock);
    _save();
    notifyListeners();
    return (slot, given);
  }

  // --- Coins and achievements ----------------------------------------------

  int get coins => _coins;

  bool hasAchievement(AchievementId id) => _achievements.contains(id);

  /// A drop set off a chain of [steps] (any mode). Returns the achievement
  /// it unlocked, if any.
  Achievement? recordChain(int steps) {
    if (steps < 2) return null;
    final a = _unlockAchievement(AchievementId.firstChain);
    if (a != null) {
      _save();
      notifyListeners();
    }
    return a;
  }

  /// A Classic round set a new best score.
  Achievement? recordPersonalBest() {
    final a = _unlockAchievement(AchievementId.personalBest);
    if (a != null) {
      _save();
      notifyListeners();
    }
    return a;
  }

  /// Unlocks [id] and pays its coins, once. Returns null if already had.
  Achievement? _unlockAchievement(AchievementId id) {
    if (!_achievements.add(id)) return null;
    final a = Achievements.of(id);
    _coins += a.coins;
    return a;
  }

  /// Progress towards an achievement, as (have, need).
  (int, int) achievementProgress(Achievement a) {
    final target = a.target;
    if (target != null && a.metric != Metric.event) {
      return (hasAchievement(a.id) ? target : math.min(stat(a.metric), target), target);
    }
    return (hasAchievement(a.id) ? 1 : 0, 1);
  }

  // --- Cosmetics -----------------------------------------------------------

  bool owns(Cosmetic c) => c.unlock is FreeUnlock || _owned.contains(c.id);

  Cosmetic get balls => _balls;
  Cosmetic get shape => _shape;
  Cosmetic get sky => _sky;
  Cosmetic selected(CosmeticKind kind) => switch (kind) {
    CosmeticKind.balls => _balls,
    CosmeticKind.shape => _shape,
    CosmeticKind.sky => _sky,
  };

  /// Adds coins without saving. Developer screenshot runs only (POP_COINS),
  /// on an in-memory save.
  void grantCoinsForScreenshots(int amount) {
    assert(_prefs == null, 'only for in-memory saves');
    if (_prefs != null) return;
    _coins += amount;
    notifyListeners();
  }

  /// Adds coins the player won (the weekly leaderboard prize).
  void earn(int amount) {
    if (amount <= 0) return;
    _coins += amount;
    _save();
    notifyListeners();
  }

  /// Adds a gift from the studio: coins, and [count] of [item].
  void receive({int coins = 0, PowerUp? item, int count = 0}) {
    _coins += math.max(0, coins);
    if (item != null) _stock[item] = math.min(PowerUp.maxStock, stock(item) + math.max(0, count));
    _save();
    notifyListeners();
  }

  /// Pays [amount] coins (for boosters). Returns false, and pays nothing,
  /// if the player can't afford it.
  bool spend(int amount) {
    if (amount < 0 || _coins < amount) return false;
    if (amount == 0) return true;
    _coins -= amount;
    _save();
    notifyListeners();
    return true;
  }

  // --- Power-ups -------------------------------------------------------------

  /// How many of [p] the player has.
  int stock(PowerUp p) => _stock[p] ?? 0;

  /// Buys [count] of [p]. Returns false, and pays nothing, if the coins
  /// don't cover it or it would go over [PowerUp.maxStock].
  bool buyPowerUp(PowerUp p, int count) {
    if (count <= 0 || stock(p) + count > PowerUp.maxStock) return false;
    final cost = priceNow(p.price) * count;
    if (_coins < cost) return false;
    _coins -= cost;
    _stock[p] = stock(p) + count;
    _save();
    notifyListeners();
    return true;
  }

  /// Buys [b]. Returns false, and pays nothing, if the coins don't cover
  /// it. Items over [PowerUp.maxStock] are capped.
  bool buyBundle(Bundle b) {
    if (_coins < priceNow(b.price)) return false;
    _coins -= priceNow(b.price);
    for (final e in b.items.entries) {
      _stock[e.key] = (stock(e.key) + e.value).clamp(0, PowerUp.maxStock);
    }
    _save();
    notifyListeners();
    return true;
  }

  /// Uses one [p]. Returns false if there is none.
  bool usePowerUp(PowerUp p) {
    final have = stock(p);
    if (have <= 0) return false;
    _stock[p] = have - 1;
    _save();
    notifyListeners();
    return true;
  }

  /// Gives one [p] back (an undone move had used it).
  void grantPowerUp(PowerUp p) {
    _stock[p] = (stock(p) + 1).clamp(0, PowerUp.maxStock);
    _save();
    notifyListeners();
  }

  /// Gives [count] of [p] without paying. Developer screenshot runs only
  /// (POP_STOCK), on an in-memory save.
  void grantPowerUpsForScreenshots(PowerUp p, int count) {
    if (_prefs != null) return;
    _stock[p] = stock(p) + count;
    notifyListeners();
  }

  /// Unlocks a coin cosmetic. Returns false if it isn't for sale, is
  /// already owned, or the player can't afford it.
  bool buy(Cosmetic c) {
    final unlock = c.unlock;
    if (unlock is! CoinUnlock || owns(c) || _coins < unlock.price) return false;
    _coins -= unlock.price;
    _owned.add(c.id);
    _checkMedals();
    _save();
    notifyListeners();
    return true;
  }

  /// Uses an owned cosmetic. Returns false if it isn't owned.
  bool select(Cosmetic c) {
    if (!owns(c)) return false;
    switch (c.kind) {
      case CosmeticKind.balls:
        _balls = c;
      case CosmeticKind.shape:
        _shape = c;
      case CosmeticKind.sky:
        _sky = c;
    }
    _save();
    notifyListeners();
    return true;
  }

  // --- Avatar parts ---------------------------------------------------------

  /// Owns the shop item [id] (characters and the like, bought with
  /// [buyItem]).
  bool ownsItem(String id) => _owned.contains(id);

  /// Buys the shop item [id] for [price] coins. Returns false, and pays
  /// nothing, if already owned or the coins don't cover it.
  bool buyItem(String id, int price) {
    if (!_buyExtra(id, price)) return false;
    _save();
    notifyListeners();
    return true;
  }

  /// Buys an extra by its id and price. Returns false, and pays nothing, if
  /// already owned or the coins don't cover it.
  bool _buyExtra(String id, int price) {
    if (_owned.contains(id) || _coins < price) return false;
    _coins -= price;
    _owned.add(id);
    _checkMedals();
    return true;
  }

  /// Forgets everything, as on a new install (Delete my data).
  void eraseAll() {
    _best.clear();
    _rewarded.clear();
    _skipped.clear();
    _unlocked = 1;
    _coins = 0;
    _stock.clear();
    _achievements.clear();
    _stars.clear();
    _stats.clear();
    _giftDay = _spinWeek = null;
    _giftStreak = _week = _weekPoints = _streak = 0;
    _medals.clear();
    medalUps.value = null;
    _owned.clear();
    _balls = Cosmetics.defaultBalls;
    _shape = Cosmetics.defaultShape;
    _sky = Cosmetics.defaultSky;
    final prefs = _prefs;
    if (prefs != null) {
      for (final key in prefs.getKeys().where((k) => _groups.any(k.startsWith)).toList()) {
        prefs.remove(key);
      }
    }
    notifyListeners();
  }

  /// What every key saved here starts with.
  static const _groups = ['progress.', 'daily.', 'spin.', 'board.', 'medals.', 'style.'];

  void _save() {
    final prefs = _prefs;
    if (prefs == null) return;
    prefs.setStringList(_completedKey, [for (final e in _best.entries) '${e.key}:${e.value}']);
    prefs.setStringList(_rewardedKey, [for (final l in _rewarded) '$l']);
    prefs.setStringList(_skippedKey, [for (final l in _skipped) '$l']);
    prefs.setInt(_unlockedKey, _unlocked);
    prefs.setInt(_coinsKey, _coins);
    prefs.setStringList(_stockKey, [for (final e in _stock.entries) '${e.key.name}:${e.value}']);
    prefs.setStringList(_achievementsKey, [for (final a in _achievements) a.name]);
    prefs.setStringList(_ownedKey, _owned.toList());
    prefs.setStringList(_starsKey, [for (final e in _stars.entries) '${e.key}:${e.value}']);
    prefs.setStringList(_statsKey, [for (final e in _stats.entries) '${e.key.name}:${e.value}']);
    if (_giftDay case final d?) prefs.setInt(_giftDayKey, d);
    prefs.setInt(_giftStreakKey, _giftStreak);
    if (_spinWeek case final w?) prefs.setInt(_spinWeekKey, w);
    prefs.setInt(_weekKey, _week);
    prefs.setInt(_weekPointsKey, _weekPoints);
    prefs.setInt(_streakKey, _streak);
    prefs.setString(_medalsKey, MedalCode.encode(_medals));
    prefs.setString(_ballsKey, _balls.id);
    prefs.setString(_shapeKey, _shape.id);
    prefs.setString(_skyKey, _sky.id);
  }
}
