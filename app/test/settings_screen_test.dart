import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/app_info.dart';
import 'package:project_pop/game/palette.dart';
import 'package:project_pop/online/leaderboard_api.dart';
import 'package:project_pop/online/online.dart';
import 'package:project_pop/progress/cosmetics.dart';
import 'package:project_pop/progress/progress.dart';
import 'package:project_pop/render/piece_art.dart';
import 'package:project_pop/services/links.dart';
import 'package:project_pop/services/settings.dart';
import 'package:project_pop/ui/light_line.dart';
import 'package:project_pop/ui/pause_menu.dart';
import 'package:project_pop/ui/settings_sheet.dart';
import 'package:project_pop/ui/style_screen.dart';
import 'package:project_pop/ui/welcome_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A server that can't be reached when deleting.
class _Unreachable extends DemoApi {
  @override
  Future<void> delete(String id, String secret) async => throw const OnlineFailure(OnlineError.offline);
}

void main() {
  tearDown(() => Palette.setLight(Palette.standardLight));

  void phone(WidgetTester tester, [Size size = const Size(320, 568)]) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> openSettings(WidgetTester tester,
      {Settings? settings, required Online online, Progress? progress, VoidCallback? onErased, VoidCallback? onHowToPlay}) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(
        onPressed: () => showSettingsSheet(
          context,
          settings: settings ?? Settings.memory(),
          online: online,
          progress: progress ?? Progress.memory(),
          onTap: () {},
          onHowToPlay: onHowToPlay ?? () {},
          onErased: onErased ?? () {},
        ),
        child: const Text('open'),
      ),
    ))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> tapRow(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  test('the version shown is the real one', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: ${AppInfo.version}+${AppInfo.build}\n'));
  });

  group('shiny to light', () {
    test('starts on standard and is saved', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await Settings.load();
      expect(s.light, 0.5);
      s.light = 0.9;
      expect((await Settings.load()).light, 0.9);
    });

    test('the colours themselves change, not the shadows', () {
      final standard = HSVColor.fromColor(Palette.balls.first);
      Palette.setLight(0);
      expect(HSVColor.fromColor(Palette.balls.first).saturation, greaterThan(standard.saturation + 0.15));
      expect(Palette.shine, closeTo(1, 1e-9));
      Palette.setLight(1);
      expect(HSVColor.fromColor(Palette.balls.first).saturation, lessThan(standard.saturation - 0.15));
      expect(Palette.shine, closeTo(0.7, 1e-9));
    });

    testWidgets('one line in the pause menu, which fits a small phone', (tester) async {
      phone(tester);
      final s = Settings.memory();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: PauseMenu(settings: s, onResume: () {}, onRestart: () {}, onHowToPlay: () {}, onHome: () {})),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsOneWidget);
      await tester.drag(find.byType(Slider), const Offset(60, 0));
      await tester.pumpAndSettle();
      expect(s.light, greaterThan(0.6));
      await tapRow(tester, 'Home');
    });

    testWidgets('and in Shapes, where you can change your name too', (tester) async {
      phone(tester, const Size(390, 844));
      await tester.runAsync(PieceArt.load);
      final online = Online.memory(name: 'Poppy');
      await tester.pumpWidget(MaterialApp(
        // Larger text, as some players have.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: Scaffold(
          body: StyleScreen(
            progress: Progress.memory(), settings: Settings.memory(), online: online, //
            onBack: () {}, onTap: () {}, onBought: () {}, onDeny: () {},
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(LightLine), findsOneWidget);
      expect(find.text('Frames'), findsNothing);
      // Every name is the same size and none is cut off.
      final sizes = <double?>{};
      for (final shape in Cosmetics.ofKind(CosmeticKind.shape)) {
        final name = find.text(shape.name);
        sizes.add(tester.widget<Text>(name).style!.fontSize);
        final text = tester.renderObject<RenderParagraph>(find.descendant(of: name, matching: find.byType(RichText)));
        expect(text.getMaxIntrinsicWidth(double.infinity), lessThanOrEqualTo(text.size.width + 0.01), reason: shape.name);
      }
      expect(sizes.length, 1);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(NameForm), findsOneWidget);
    });
  });

  group('Settings', () {
    testWidgets('changes the name', (tester) async {
      phone(tester);
      final online = Online.memory(name: 'Poppy');
      await openSettings(tester, online: online);
      await tapRow(tester, 'Edit');
      await tester.enterText(find.byType(TextField), 'Bubbles7');
      await tester.pumpAndSettle();
      await tapRow(tester, 'Save');
      expect(online.name, 'Bubbles7');
      expect(find.text('Bubbles7'), findsOneWidget);
    });

    testWidgets('writes to the studio, or shows the address without an email app', (tester) async {
      phone(tester);
      final before = Links.open;
      addTearDown(() => Links.open = before);
      final opened = <Uri>[];
      Links.open = (uri) async {
        opened.add(uri);
        return opened.length < 3;
      };
      await openSettings(tester, online: Online.memory(name: 'Poppy'));
      await tapRow(tester, 'Contact us');
      expect(opened.last.toString(), 'mailto:elishakov.studio@gmail.com?subject=Hello%20(Bubblop%20${AppInfo.version})');
      expect(opened.last.toString(), isNot(contains('Poppy')));
      await tapRow(tester, 'Privacy policy');
      expect(opened.last, AppInfo.privacyPolicy);
      await tapRow(tester, 'Report a problem');
      expect(find.text('EMAIL US'), findsOneWidget);
    });

    testWidgets('How to play closes it', (tester) async {
      phone(tester);
      var played = false;
      await openSettings(tester, online: Online.memory(name: 'Poppy'), onHowToPlay: () => played = true);
      await tapRow(tester, 'How to play');
      expect(played, isTrue);
      expect(find.text('SETTINGS'), findsNothing);
    });
  });

  group('Delete my data', () {
    testWidgets('asks first, then forgets everything', (tester) async {
      phone(tester);
      SharedPreferences.setMockInitialValues({});
      final settings = await Settings.load();
      final progress = await Progress.load();
      final online = await Online.load(api: DemoApi());
      await online.setName('Poppy');
      settings
        ..music = false
        ..light = 0.9
        ..recordRound(500, level: 3);
      progress
        ..completeLevel(1, score: 900, stars: 3)
        ..claimGift(DateTime(2026, 12, 22))
        ..earn(1000);
      var erased = false;
      await openSettings(tester, settings: settings, online: online, progress: progress, onErased: () => erased = true);

      await tapRow(tester, 'Delete my data');
      await tapRow(tester, 'Keep playing');
      expect(progress.completedCount, 1);
      expect(online.name, 'Poppy');

      await tapRow(tester, 'Delete my data');
      await tapRow(tester, 'Delete everything');
      expect(erased, isTrue);
      expect(find.text('SETTINGS'), findsNothing);
      for (final (p, s, o) in [
        (progress, settings, online),
        (await Progress.load(), await Settings.load(), await Online.load()),
      ]) {
        expect((p.coins, p.completedCount, p.unlockedLevel, p.totalStars, p.giftStreak), (0, 0, 1, 0, 0));
        expect((s.music, s.light, s.best, s.bestLevel), (true, 0.5, 0, 0));
        expect((o.name, o.signedUp), (null, false));
      }
      expect(progress.completeLevel(1, score: 10)!.firstTime, isTrue);
    });

    testWidgets('deletes nothing when the name cannot be taken off Ranks', (tester) async {
      phone(tester);
      final online = Online.memory(api: _Unreachable());
      await online.setName('Poppy');
      final progress = Progress.memory()..earn(50);
      await openSettings(tester, online: online, progress: progress);
      await tapRow(tester, 'Delete my data');
      await tapRow(tester, 'Delete everything');
      expect(find.text('NO INTERNET'), findsOneWidget);
      expect((online.name, progress.coins), ('Poppy', 50));
    });
  });
}
