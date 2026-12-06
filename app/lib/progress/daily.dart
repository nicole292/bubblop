import 'dart:math' as math;

import 'cosmetics.dart';
import 'power_ups.dart';

/// Days counted from 1 January 2026 in the phone's own time zone, so "today"
/// changes at the player's midnight.
int dayNumber(DateTime now) => DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(2026)).inDays;

/// Weeks counted from Monday 29 December 2025: a new week starts every
/// Monday at the player's midnight.
int weekNumber(DateTime now) => (dayNumber(now) + 3) ~/ 7;

/// One day's present in the daily gift: coins and sometimes a power-up.
class DailyGift {
  const DailyGift(this.day, this.coins, [this.powerUp]);

  /// Day of the streak, 1–7.
  final int day;
  final int coins;
  final PowerUp? powerUp;

  /// The week of gifts; day 7 is the big one, then it starts again.
  static const week = [
    DailyGift(1, 20),
    DailyGift(2, 30),
    DailyGift(3, 20, PowerUp.bomb),
    DailyGift(4, 40),
    DailyGift(5, 30, PowerUp.rainbow),
    DailyGift(6, 60),
    DailyGift(7, 100, PowerUp.freeze),
  ];

  static DailyGift forStreak(int streak) => week[(streak - 1) % week.length];
}

/// A prize on the weekly lucky wheel.
class SpinPrize {
  const SpinPrize(this.label, {this.coins = 0, this.powerUp, this.count = 1, this.weight = 1, this.shape = false});

  final String label;
  final int coins;
  final PowerUp? powerUp;
  final int count;

  /// How likely it is, relative to the others.
  final int weight;

  /// A shape not owned yet (coins instead if every shape is owned).
  final bool shape;

  static const wheel = [
    SpinPrize('100 coins', coins: 100, weight: 6),
    SpinPrize('3 bombs', powerUp: PowerUp.bomb, count: 3, weight: 4),
    SpinPrize('200 coins', coins: 200, weight: 4),
    SpinPrize('2 rainbows', powerUp: PowerUp.rainbow, count: 2, weight: 4),
    SpinPrize('400 coins', coins: 400, weight: 2),
    SpinPrize('2 lightning', powerUp: PowerUp.lightning, count: 2, weight: 3),
    SpinPrize('1000 coins', coins: 1000, weight: 1),
    SpinPrize('New shape!', shape: true, weight: 2),
  ];

  /// Picks a slot on [wheel], weighted.
  static int pick(math.Random random) {
    final total = wheel.fold(0, (sum, p) => sum + p.weight);
    var r = random.nextInt(total);
    for (final (i, p) in wheel.indexed) {
      if (r < p.weight) return i;
      r -= p.weight;
    }
    return 0;
  }

  /// Coins given instead of a shape when the player owns every shape.
  static const allShapesCoins = 150;
}

/// A coin shape the player doesn't own yet, for the wheel's shape prize.
Cosmetic? unownedShape(bool Function(Cosmetic) owns, math.Random random) {
  final options = [
    for (final c in Cosmetics.ofKind(CosmeticKind.shape))
      if (!owns(c) && c.unlock is CoinUnlock) c,
  ];
  return options.isEmpty ? null : options[random.nextInt(options.length)];
}
