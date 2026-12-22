import 'package:flutter/material.dart' show IconData, Icons, Color;

import 'achievements.dart';

/// How far a medal has gone: each step needs a bigger number.
enum MedalTier {
  none('Locked', Color(0xFFC9CEDF), 0),
  bronze('Bronze', Color(0xFFD9894A), 50),
  silver('Silver', Color(0xFFB8C4D6), 100),
  gold('Gold', Color(0xFFFFC21A), 250),
  diamond('Diamond', Color(0xFF6FE3FF), 500);

  const MedalTier(this.label, this.color, this.coins);
  final String label;
  final Color color;

  /// Coins paid when this tier is reached.
  final int coins;

  /// Points towards the Medals leaderboard (0–4).
  int get points => index;
}

/// The medals: things players do a lot of, each in four tiers from bronze
/// to diamond. Players can compare them on Ranks.
enum MedalKind {
  streak('Hot streak', 'Win levels in a row without losing', Icons.local_fire_department_rounded, Metric.winStreak, [3, 7, 15, 30]),
  perfect('Perfectionist', 'Win levels with all 3 stars', Icons.star_rounded, Metric.perfects, [10, 50, 200, 600]),
  climber('Climber', 'Complete levels', Icons.terrain_rounded, Metric.levels, [25, 100, 500, 1500]),
  popper('Popper', 'Pop balls', Icons.bubble_chart_rounded, Metric.popped, [1000, 10000, 50000, 200000]),
  chains('Chain king', 'Set off chains of ×3 or more', Icons.link_rounded, Metric.bigChains, [10, 50, 250, 1000]),
  scorer('High scorer', 'Best score in Classic', Icons.speed_rounded, Metric.classicBest, [2000, 10000, 30000, 80000]),
  daily('Loyal', 'Days in a row you opened the daily gift', Icons.calendar_month_rounded, Metric.giftStreak, [3, 7, 30, 100]),
  champion('Champion', 'Weeks in the top 10', Icons.emoji_events_rounded, Metric.weeklyTop10, [1, 3, 10, 25]),
  clean('No help', 'Win levels without power-ups or undo', Icons.verified_rounded, Metric.cleanWins, [10, 50, 200, 500]),
  collector('Collector', 'Shapes and Blop parts unlocked', Icons.collections_rounded, Metric.collected, [3, 10, 25, 50]);

  const MedalKind(this.title, this.description, this.icon, this.metric, this.targets);
  final String title;
  final String description;
  final IconData icon;
  final Metric metric;

  /// What bronze, silver, gold and diamond need.
  final List<int> targets;

  /// The tier [value] reaches.
  MedalTier tierFor(int value) {
    var tier = MedalTier.none;
    for (var i = 0; i < targets.length; i++) {
      if (value >= targets[i]) tier = MedalTier.values[i + 1];
    }
    return tier;
  }

  /// What the next tier after [tier] needs, or null at diamond.
  int? nextTarget(MedalTier tier) => tier == MedalTier.diamond ? null : targets[tier.index];
}

/// A medal that just went up a tier.
class MedalUp {
  const MedalUp(this.kind, this.tier);
  final MedalKind kind;
  final MedalTier tier;
}

/// Medals as sent to the leaderboard: one digit (the tier) per [MedalKind],
/// with a 0 in the place of a medal that is no longer in the game.
abstract final class MedalCode {
  /// Where the retired medal's digit was: old saves still have it.
  static const _retired = 9;

  static String encode(Map<MedalKind, MedalTier> tiers) =>
      ([for (final k in MedalKind.values) (tiers[k] ?? MedalTier.none).index]..insert(_retired, 0)).join();

  static Map<MedalKind, MedalTier> decode(String? code) => {
        for (final k in MedalKind.values) k: _tierAt(code, k.index < _retired ? k.index : k.index + 1),
      };

  static MedalTier _tierAt(String? code, int i) => code != null && i < code.length
      ? MedalTier.values[(int.tryParse(code[i]) ?? 0).clamp(0, MedalTier.values.length - 1)]
      : MedalTier.none;

  /// Total medal points (bronze 1 … diamond 4).
  static int points(Map<MedalKind, MedalTier> tiers) => tiers.values.fold(0, (a, t) => a + t.points);

  /// The best few medals, highest tier first, for showing next to a name.
  static List<(MedalKind, MedalTier)> best(Map<MedalKind, MedalTier> tiers, {int count = 3}) {
    final list = [for (final e in tiers.entries) if (e.value != MedalTier.none) (e.key, e.value)]
      ..sort((a, b) => b.$2.index - a.$2.index);
    return list.take(count).toList();
  }
}
