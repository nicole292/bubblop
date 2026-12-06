import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/online/leaderboard_api.dart';
import 'package:project_pop/online/names.dart';
import 'package:project_pop/online/online.dart';
import 'package:project_pop/progress/medals.dart';
import 'package:project_pop/progress/progress.dart';
import 'package:project_pop/services/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('player names', () {
    test('3 to 14 letters, numbers or _', () {
      expect(PlayerNames.problem('Al'), isNotNull);
      expect(PlayerNames.problem('Bubbly_Fox12'), isNull);
      expect(PlayerNames.problem('no spaces'), isNotNull);
      expect(PlayerNames.problem('ThisNameIsWayTooLong'), isNotNull);
    });

    test('rude names are refused, even spelled with numbers', () {
      expect(PlayerNames.problem('sh1tface'), isNotNull);
      expect(PlayerNames.problem('Classy'), isNull, reason: 'innocent words stay allowed');
    });

    test('random names are always allowed', () {
      final r = math.Random(1);
      for (var i = 0; i < 200; i++) {
        expect(PlayerNames.problem(PlayerNames.random(r)), isNull);
      }
    });
  });

  group('online', () {
    test('choosing a name signs up; a taken name is refused', () async {
      final api = DemoApi();
      final online = Online.memory(api: api);
      expect(await online.setName('StarPopper'), OnlineError.taken);
      expect(online.hasName, isFalse);
      expect(await online.setName('NewPlayer1'), isNull);
      expect(online.signedUp, isTrue);
      expect(online.name, 'NewPlayer1');
    });

    test('without a server the name is still kept', () async {
      final online = Online.memory();
      expect(await online.setName('Offline_Kid'), isNull);
      expect(online.name, 'Offline_Kid');
      expect(online.signedUp, isFalse);
    });

    test('numbers are sent, and the player shows on the boards', () async {
      final api = DemoApi();
      final online = Online.memory(api: api);
      await online.setName('Climber');
      final progress = Progress.memory();
      for (var l = 1; l <= 3; l++) {
        progress.completeLevel(l, score: 5000, stars: 3);
      }
      await online.sync(progress, Settings.memory());
      final rank = await online.myRank(Board.stars);
      expect(rank.value, 9);
      expect(rank.rank, isNotNull);
      expect(rank.aheadName, isNotNull, reason: 'someone to beat');
      final week = await online.myRank(Board.week);
      expect(week.value, 15000);
    });

    test('a top 10 finish last week pays once', () async {
      final api = DemoApi()..lastWeekResult = const LastWeek(week: 40, rank: 2, points: 9000);
      final online = Online.memory(api: api);
      await online.setName('Winner');
      final progress = Progress.memory();
      final prize = await online.pendingPrize();
      expect(prize, (2, 300));
      online.claimPrize(progress, prize!.$2);
      // The prize, plus the first Champion medal.
      expect(progress.coins, 300 + MedalTier.bronze.coins);
      expect(progress.medal(MedalKind.champion), MedalTier.bronze);
      expect(await online.pendingPrize(), isNull, reason: 'only once');
    });

    test('the name is saved on the device, and can be deleted', () async {
      SharedPreferences.setMockInitialValues({});
      final online = await Online.load(api: DemoApi());
      await online.setName('Keeper');
      online.setAvatar('kitty');
      final again = await Online.load(api: DemoApi());
      expect(again.name, 'Keeper');
      expect(again.avatar, 'kitty');
      expect(await online.deleteMe(), isTrue);
      expect((await Online.load()).hasName, isFalse);
    });
  });
}
