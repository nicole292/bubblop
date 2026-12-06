enum AchievementId {
  firstLevel,
  firstChain,
  fiveLevels,
  tenLevels,
  personalBest,
  allLevels,
  // Added in 1.5.0.
  fiftyLevels,
  stars30,
  stars150,
  stars500,
  pop1000,
  pop10000,
  bigChains10,
  fever5,
  giftStreak7,
  challenges7,
  cleanWins10,
}

/// What an achievement counts. [event] ones unlock once when something
/// happens (no count to show).
enum Metric { levels, stars, popped, bigChains, fevers, giftStreak, challenges, cleanWins, event }

/// A milestone. Each unlocks once and pays its coins once, at that moment,
/// when its [metric] reaches [target].
class Achievement {
  const Achievement(this.id, this.title, this.description, this.coins, {this.metric = Metric.event, this.target});

  final AchievementId id;
  final String title;
  final String description;
  final int coins;
  final Metric metric;

  /// The count [metric] must reach (null for an event).
  final int? target;
}

abstract final class Achievements {
  static const all = [
    Achievement(AchievementId.firstLevel, 'First win', 'Complete your first level', 20,
        metric: Metric.levels, target: 1),
    Achievement(AchievementId.firstChain, 'Chain reaction', 'Set off a chain of 2 or more', 20),
    Achievement(AchievementId.fiveLevels, 'Getting going', 'Complete 5 levels', 40, metric: Metric.levels, target: 5),
    Achievement(AchievementId.tenLevels, 'On a roll', 'Complete 10 levels', 60, metric: Metric.levels, target: 10),
    Achievement(AchievementId.fiftyLevels, 'Halfway hero', 'Complete 50 levels', 150,
        metric: Metric.levels, target: 50),
    Achievement(AchievementId.stars30, 'Star collector', 'Collect 30 stars', 60, metric: Metric.stars, target: 30),
    Achievement(AchievementId.stars150, 'Shooting star', 'Collect 150 stars', 200, metric: Metric.stars, target: 150),
    Achievement(AchievementId.stars500, 'Galaxy', 'Collect 500 stars', 500, metric: Metric.stars, target: 500),
    Achievement(AchievementId.pop1000, 'Pop star', 'Pop 1,000 balls', 80, metric: Metric.popped, target: 1000),
    Achievement(AchievementId.pop10000, 'Pop legend', 'Pop 10,000 balls', 300,
        metric: Metric.popped, target: 10000),
    Achievement(AchievementId.bigChains10, 'Chain master', 'Set off 10 chains of ×3 or more', 120,
        metric: Metric.bigChains, target: 10),
    Achievement(AchievementId.fever5, 'On fire', 'Reach Fever 5 times', 100, metric: Metric.fevers, target: 5),
    Achievement(AchievementId.giftStreak7, 'Every day', 'Open the daily gift 7 days in a row', 150,
        metric: Metric.giftStreak, target: 7),
    Achievement(AchievementId.challenges7, 'Challenger', 'Win 7 daily challenges', 150,
        metric: Metric.challenges, target: 7),
    Achievement(AchievementId.cleanWins10, 'No help needed', 'Win 10 levels without power-ups or undo', 150,
        metric: Metric.cleanWins, target: 10),
    Achievement(AchievementId.personalBest, 'Personal best', 'Set a new best score in Classic', 30),
    Achievement(AchievementId.allLevels, 'Bubblop master', 'Complete all 1,000 levels', 1500,
        metric: Metric.levels, target: 1000),
  ];

  static Achievement of(AchievementId id) => all.firstWhere((a) => a.id == id);
}
