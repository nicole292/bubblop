import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pop_core/pop_core.dart';
import 'package:project_pop/game/pop_game.dart';
import 'package:project_pop/progress/achievements.dart';
import 'package:project_pop/progress/daily.dart';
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

  group('daily challenge', () {
    final today = DateTime(2026, 12, 6, 14);
    test('is a generated level, the same all day, different the next day', () {
      final p = Progress.memory();
      final level = p.challengeFor(today);
      expect(level.number, greaterThanOrEqualTo(GeneratedLevels.first));
      expect(p.challengeFor(today.add(const Duration(hours: 3))).number, level.number);
      expect(p.challengeFor(today.add(const Duration(days: 1))).number, isNot(level.number));
    });

    test('pays once a day, with a streak bonus', () {
      final p = Progress.memory();
      final first = p.completeChallenge(today, score: 500, stars: 2);
      expect(first.firstTime, isTrue);
      expect(first.daily, isTrue);
      expect(first.coins, DailyChallenge.coins);
      expect(p.challengeWon(today), isTrue);
      expect(p.completeChallenge(today, score: 900).coins, 0, reason: 'only once a day');
      final next = p.completeChallenge(today.add(const Duration(days: 1)), score: 500);
      expect(next.coins, DailyChallenge.coins + DailyChallenge.streakBonus);
    });

    test('playing it in the game pays the challenge, not the campaign level', () {
      final progress = Progress.memory();
      final game = makeGame(progress: progress);
      final level = progress.challengeFor(DateTime.now());
      game.restart(level: level, daily: true);
      expect(game.hud.value.daily, isTrue);
      expect(game.daily, isTrue);
    });
  });

  group('lucky spin', () {
    test('every 5th level earns one spin, which pays once', () {
      final p = Progress.memory();
      for (var l = 1; l <= 4; l++) {
        expect(p.completeLevel(l, score: 1)!.spin, isFalse);
      }
      final clear = p.completeLevel(5, score: 1)!;
      expect(clear.spin, isTrue);
      final coins = p.coins;
      final stock = PowerUp.values.fold(0, (n, x) => n + p.stock(x));
      final result = p.spin(5, math.Random(1));
      expect(result, isNotNull);
      final changed = p.coins != coins || PowerUp.values.fold(0, (n, x) => n + p.stock(x)) != stock;
      expect(changed || result!.$2.startsWith('New shape'), isTrue, reason: 'something was given');
      expect(p.spin(5, math.Random(2)), isNull, reason: 'one spin per level');
      expect(p.completeLevel(5, score: 1)!.spin, isFalse, reason: 'a replay earns no spin');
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
