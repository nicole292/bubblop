import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pop_core/pop_core.dart';
import 'package:project_pop/game/pop_game.dart';
import 'package:project_pop/progress/achievements.dart';
import 'package:project_pop/progress/daily.dart';
import 'package:project_pop/progress/extras.dart';
import 'package:project_pop/progress/power_ups.dart';
import 'package:project_pop/progress/progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../packages/pop_core/test/level_solutions.dart';
import 'level_flow_test.dart' show makeGame, finishAnimations;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('stars', () {
    test('a level keeps its best stars, and they add up', () {
      final p = Progress.memory();
      expect(p.completeLevel(1, score: 100, stars: 2)!.stars, 2);
      final again = p.completeLevel(1, score: 50, stars: 1)!;
      expect(again.stars, 2, reason: 'the best is kept');
      expect(p.completeLevel(1, score: 50, stars: 3)!.starsBefore, 2);
      p.completeLevel(2, score: 100, stars: 1);
      expect(p.totalStars, 4);
    });

    test('winning a level in the game gives stars for how quickly', () {
      final progress = Progress.memory();
      final game = makeGame(progress: progress);
      game.restart(level: Campaign.level(1));
      for (final c in levelSolutions[1]!) {
        game.dropAt(c);
      }
      finishAnimations(game);
      final clear = game.hud.value.levelClear!;
      expect(clear.stars, Campaign.starsFor(1, levelSolutions[1]!.length));
      expect(progress.starsOn(1), clear.stars);
    });

    test('stars are saved', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await Progress.load();
      p.completeLevel(1, score: 100, stars: 3);
      expect((await Progress.load()).starsOn(1), 3);
    });
  });

  group('daily gift', () {
    final day1 = DateTime(2026, 12, 1, 9);
    test('once a day, and the streak grows on following days', () {
      final p = Progress.memory();
      expect(p.pendingGift(day1)!.day, 1);
      final coins = p.coins;
      final (gift, _) = p.claimGift(day1)!;
      expect(p.coins, coins + gift.coins);
      expect(p.pendingGift(day1), isNull, reason: 'already opened today');
      expect(p.claimGift(day1.add(const Duration(hours: 5))), isNull);
      final day2 = day1.add(const Duration(days: 1));
      expect(p.pendingGift(day2)!.day, 2);
      p.claimGift(day2);
      expect(p.giftStreak, 2);
    });

    test('a missed day starts the streak again', () {
      final p = Progress.memory();
      p.claimGift(day1);
      p.claimGift(day1.add(const Duration(days: 1)));
      expect(p.pendingGift(day1.add(const Duration(days: 3)))!.day, 1);
    });

    test('day 3 gives a bomb, and 7 days in a row earn the award', () {
      final p = Progress.memory();
      for (var d = 0; d < 7; d++) {
        p.claimGift(day1.add(Duration(days: d)));
        if (d == 2) expect(p.stock(PowerUp.bomb), 1);
      }
      expect(p.hasAchievement(AchievementId.giftStreak7), isTrue);
    });
  });

  group('lucky spin', () {
    final monday = DateTime(2026, 12, 7, 10);
    test('one spin a week, which pays once', () {
      final p = Progress.memory();
      expect(p.canSpin(monday), isTrue);
      final coins = p.coins;
      final stock = PowerUp.values.fold(0, (n, x) => n + p.stock(x));
      final result = p.spin(monday, math.Random(1));
      expect(result, isNotNull);
      final changed = p.coins != coins || PowerUp.values.fold(0, (n, x) => n + p.stock(x)) != stock;
      expect(changed || result!.$2.startsWith('New shape'), isTrue, reason: 'something was given');
      expect(p.spin(monday.add(const Duration(days: 6)), math.Random(2)), isNull, reason: 'same week (Sunday)');
      expect(p.daysToNextSpin(monday), 7);
      expect(p.canSpin(monday.add(const Duration(days: 7))), isTrue, reason: 'next Monday');
    });

    test('every prize on the wheel can come up', () {
      final seen = <int>{};
      final random = math.Random(3);
      for (var i = 0; i < 2000; i++) {
        seen.add(SpinPrize.pick(random));
      }
      expect(seen.length, SpinPrize.wheel.length);
    });
  });

  group('shop extras', () {
    test('pop effects and frames are bought once, then used', () {
      final p = Progress.memory()..grantCoinsForScreenshots(2000);
      expect(p.party, Celebration.confetti, reason: 'confetti is free');
      expect(p.buyParty(Celebration.hearts), isTrue);
      expect(p.party, Celebration.hearts);
      expect(p.coins, 2000 - Celebration.hearts.price);
      expect(p.buyParty(Celebration.hearts), isFalse, reason: 'already owned');
      p.selectParty(Celebration.confetti);
      expect(p.party, Celebration.confetti);
      p.selectParty(Celebration.gems);
      expect(p.party, Celebration.confetti, reason: 'not owned');
      expect(p.buyFrame(NameFrame.crown), isTrue);
      expect(p.frame, NameFrame.crown);
    });

    test('they are saved', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await Progress.load();
      p.earn(1000);
      expect(p.buyFrame(NameFrame.gold), isTrue);
      final again = await Progress.load();
      expect(again.frame, NameFrame.gold);
      expect(again.ownsFrame(NameFrame.gold), isTrue);
    });
  });

  group('weekly points', () {
    test('won levels add up this week and start again on Monday', () {
      final p = Progress.memory();
      final now = DateTime.now();
      p.completeLevel(1, score: 300);
      p.completeLevel(1, score: 200);
      expect(p.weekPoints(now), 500, reason: 'replays count too');
      expect(p.weekPoints(now.add(const Duration(days: 7))), 0);
    });
  });

  group('awards', () {
    test('counted awards unlock when their count is reached, once', () {
      final p = Progress.memory();
      final first = p.recordPlay(popped: 999);
      expect(first, isEmpty);
      final got = p.recordPlay(popped: 1);
      expect(got.map((a) => a.id), contains(AchievementId.pop1000));
      expect(p.recordPlay(popped: 5), isEmpty);
      expect(p.achievementProgress(Achievements.of(AchievementId.pop10000)), (1005, 10000));
    });

    test('a win without power-ups or undo counts as clean', () {
      final p = Progress.memory();
      p.completeLevel(1, score: 1, clean: true);
      p.completeLevel(2, score: 1);
      expect(p.stat(Metric.cleanWins), 1);
    });
  });

  group('fever and special balls', () {
    test('chains fill fever; full, points are doubled for a few drops', () {
      expect(PopGame.feverFill(1), 0);
      expect(PopGame.feverFill(2) * 3, greaterThanOrEqualTo(1), reason: 'three ×2 chains fill it');
    });

    test('an earned rainbow ball is used and can be undone', () {
      final game = makeGame(progress: Progress.memory());
      game.restart(level: Campaign.level(4));
      game.freeRainbow = 1;
      final before = game.rules.board.toPicture();
      expect(game.useSpecial(lightning: false), isTrue);
      finishAnimations(game);
      expect(game.freeRainbow, 0);
      expect(game.rules.board.toPicture(), isNot(before));
      expect(game.undo(), isTrue);
      expect(game.freeRainbow, 1, reason: 'undo gives it back');
      expect(game.rules.board.toPicture(), before);
    });

    test('without an earned ball nothing happens', () {
      final game = makeGame(progress: Progress.memory());
      game.restart(level: Campaign.level(4));
      expect(game.useSpecial(lightning: true), isFalse);
    });
  });
}
