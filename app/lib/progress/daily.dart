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
