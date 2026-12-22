import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/game/palette.dart';
import 'package:project_pop/online/crew.dart';
import 'package:project_pop/online/leaderboard_api.dart';
import 'package:project_pop/online/names.dart';
import 'package:project_pop/online/online.dart';
import 'package:project_pop/progress/progress.dart';
import 'package:project_pop/services/settings.dart';
import 'package:project_pop/ui/character_builder.dart';
import 'package:project_pop/ui/leaderboard_screen.dart';
import 'package:project_pop/ui/level_select_screen.dart';
import 'package:project_pop/ui/look_lines.dart';
import 'package:project_pop/ui/settings_sheet.dart';
import 'package:project_pop/ui/shop_sheet.dart';
import 'package:project_pop/ui/welcome_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void phone(WidgetTester tester, [Size size = const Size(390, 844)]) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  group('welcome', () {
    for (final size in const [Size(390, 844), Size(320, 568)]) {
      testWidgets('a suggested name to keep or change, avatar options behind the pencil ($size)', (tester) async {
        phone(tester, size);
        final online = Online.memory();
        var done = false;
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: WelcomeScreen(online: online, progress: Progress.memory(), onDone: () => done = true, onTap: () {}),
          ),
        ));
        final suggested = tester.widget<TextField>(find.byType(TextField)).controller!.text;
        expect(PlayerNames.problem(suggested), isNull);
        expect(find.byType(CharacterBuilder), findsNothing);

        await tester.tap(find.byIcon(Icons.edit_rounded));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(CharacterBuilder), findsOneWidget);
        await tester.ensureVisible(find.text('Done'));
        await tester.pump();
        await tester.tap(find.text('Done'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(CharacterBuilder), findsNothing);

        await tester.enterText(find.byType(TextField), 'נועה');
        await tester.ensureVisible(find.text('Save'));
        await tester.pump();
        await tester.tap(find.text('Save'));
        await tester.pump();
        expect(done, isTrue);
        expect(online.name, 'נועה');
      });
    }
  });

  test('names work in other alphabets, and rude ones are refused there too', () {
    for (final ok in ['נועה', 'גל', 'מיכל_12', 'Zoë', 'Иван', 'محمد', '小明', 'प्रिया']) {
      expect(PlayerNames.problem(ok), isNull, reason: ok);
    }
    for (final bad in ['שרמוטה', 'נועה כהן', 'א', 'Al', 'hi\u202Eyou', '😀😀😀']) {
      expect(PlayerNames.problem(bad), isNotNull, reason: bad);
    }
  });

  testWidgets('on a Hebrew phone the layout stays the same way round', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('he', 'IL')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    late TextDirection direction;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      direction = Directionality.of(context);
      return const SizedBox();
    })));
    expect(direction, TextDirection.ltr);
  });

  group('skip a level', () {
    test('costs coins, opens the next level, and the skipped one still pays when won', () async {
      SharedPreferences.setMockInitialValues({});
      final p = Progress.from(await SharedPreferences.getInstance());
      expect(p.skipLevel(), isNull, reason: 'no coins');
      p.earn(200);
      expect(p.skipLevel(), 1);
      expect(p.coins, 50);
      expect(p.currentLevel, 2);
      expect(p.isUnlocked(2), isTrue);
      expect(p.isCompleted(1), isFalse, reason: 'a skip is not a win');
      expect(p.totalStars, 0);

      final again = Progress.from(await SharedPreferences.getInstance());
      expect(again.isSkipped(1), isTrue);
      expect(again.currentLevel, 2);
      expect(again.completeLevel(1, score: 100)!.firstTime, isTrue);
      expect(again.isSkipped(1), isFalse);
      expect(again.currentLevel, 2);
    });

    testWidgets('sold in the shop, on phones of all sizes', (tester) async {
      phone(tester, const Size(320, 568));
      final p = Progress.memory()..earn(150);
      int? skipped;
      await tester.pumpWidget(MaterialApp(home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showShop(context, progress: p, onSkipped: (l) => skipped = l),
          child: const Text('open'),
        ),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Skip level 1'), 80, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      final buy = find.descendant(
        of: find.ancestor(of: find.text('Skip level 1'), matching: find.byType(Row)).first,
        matching: find.text('150'),
      );
      await tester.tap(buy);
      await tester.pumpAndSettle();
      expect(skipped, 1);
      expect(p.currentLevel, 2);
      expect(find.text('SHOP'), findsNothing);
    });
  });

  group('the map', () {
    test('shows ten levels at a time', () {
      final p = Progress.memory();
      expect(p.visibleLevels, 10);
      for (var l = 1; l <= 9; l++) {
        p.completeLevel(l, score: 1);
      }
      expect(p.visibleLevels, 10);
      p.completeLevel(10, score: 1);
      expect(p.visibleLevels, 20);
    });

    testWidgets('clouds hide the rest', (tester) async {
      phone(tester);
      final p = Progress.memory();
      for (var l = 1; l <= 8; l++) {
        p.completeLevel(l, score: 1);
      }
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: LevelSelectScreen(progress: p, onBack: () {}, onPlay: (_) {}, onAwards: () {}, onTap: () {}, onDeny: () {}),
        ),
      ));
      await tester.pump();
      await tester.drag(find.byType(ListView), const Offset(0, 3000));
      await tester.pump(const Duration(seconds: 1));
      expect(find.bySemanticsLabel(RegExp('^Level 10')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Level 11')), findsNothing);
      expect(find.text('Finish level 10 to clear the clouds!'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('the Bubblop crew', () {
    final now = DateTime(2026, 12, 23, 12);

    test('20 to 30 bots, all marked, with names nobody else has', () {
      final all = Crew.entries(Board.stars, now);
      expect(all.length, inInclusiveRange(20, 30));
      expect(all.every((e) => e.bot), isTrue);
      expect({for (final e in all) e.name}.length, all.length);
      for (final e in all) {
        expect(PlayerNames.problem(e.name), isNull, reason: e.name);
      }
    });

    test('they leave once enough real people play', () {
      final people = [for (var i = 0; i < Crew.realPlayersNeeded; i++) BoardEntry(rank: i + 1, name: 'P$i', avatar: 'cat', value: 100 - i)];
      expect(Crew.join(people, Board.stars, now).any((e) => e.bot), isFalse);
      expect(Crew.join(people.take(3).toList(), Board.stars, now).length, 3 + Crew.count);
    });

    testWidgets('Ranks works without a server and says who is a bot', (tester) async {
      phone(tester);
      final progress = Progress.memory()..completeLevel(1, score: 900, stars: 3);
      final online = Online.memory(name: 'נועה')..watch(progress, Settings.memory());
      final (entries, me) = await online.standings(Board.stars, now: now);
      expect(entries.where((e) => !e.bot).single.name, 'נועה');
      expect(me.value, 3);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: LeaderboardScreen(online: online, progress: progress, onBack: () {}, onTap: () {})),
      ));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Stars'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('BOT'), findsWidgets);
      expect(find.textContaining('Top 10 win coins'), findsNothing, reason: 'no prizes without a server');
      online.dispose();
    });
  });

  group('shine and lightness', () {
    tearDown(() => Palette.setLook(shine: 0.5, light: 0.5));

    test('start on standard and are saved', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await Settings.load();
      expect((s.shine, s.light), (0.5, 0.5));
      s.setLook(shine: 0.2, light: 0.9);
      final again = await Settings.load();
      expect((again.shine, again.light), (0.2, 0.9));
    });

    test('the lines go from matte to shiny and deep to light', () {
      Palette.setLook(shine: 0, light: 0);
      expect(Palette.shine, 0);
      expect(Palette.shade, 1.2);
      Palette.setLook(shine: 0.5, light: 0.5);
      expect(Palette.shine, closeTo(0.7, 1e-9));
      expect(Palette.shade, closeTo(0.4, 1e-9));
      final standard = Palette.balls.first;
      Palette.setLook(shine: 1, light: 1);
      expect(Palette.shine, closeTo(1.1, 1e-9));
      expect(Palette.shade, 0);
      expect(Palette.balls.first.computeLuminance(), greaterThan(standard.computeLuminance()));
    });

    testWidgets('sliding changes it, Standard puts it back, and it fits a small phone', (tester) async {
      phone(tester, const Size(320, 568));
      final s = Settings.memory();
      await tester.pumpWidget(MaterialApp(home: Builder(
        builder: (context) => TextButton(onPressed: () => showSettingsSheet(context, s), child: const Text('open')),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(LookLines));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Slider).first, const Offset(80, 0));
      await tester.pumpAndSettle();
      expect(s.shine, greaterThan(0.6));
      expect(s.light, 0.5);
      await tester.tap(find.text('Standard'));
      await tester.pumpAndSettle();
      expect(s.shine, 0.5);
    });
  });
}
