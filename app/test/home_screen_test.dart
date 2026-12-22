import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/app_info.dart';
import 'package:project_pop/online/leaderboard_api.dart';
import 'package:project_pop/online/online.dart';
import 'package:project_pop/online/studio_mail.dart';
import 'package:project_pop/progress/progress.dart';
import 'package:project_pop/services/settings.dart';
import 'package:project_pop/ui/home_screen.dart';

void main() {
  for (final size in const [Size(320, 568), Size(375, 667), Size(390, 844), Size(820, 1180)]) {
    testWidgets('every button is on the screen with all the news on ($size)', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final soon = DateTime.now().add(const Duration(days: 3));
      final api = DemoApi()
        ..settings = GameSettings(boost: 2, boostEnds: soon, sale: 25, saleEnds: soon, newestAndroid: AppInfo.build + 1);
      final online = Online.memory(api: api);
      await online.setName('Tiny');
      await online.newLetters();
      void nothing() {}
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            settings: Settings.memory()..recordRound(12345),
            progress: Progress.memory(),
            sprites: null,
            online: online,
            onLevels: nothing,
            onMap: nothing,
            onClassic: nothing,
            onRanks: nothing,
            onSpinWin: nothing,
            onStyle: nothing,
            onHowToPlay: nothing,
            onErased: nothing,
            onTap: nothing,
          ),
        ),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
      final screen = Offset.zero & size;
      for (final text in ['Classic', 'Levels', 'Shapes', 'How to play', 'New version ready · Update', '25% off in the shop · 3 days left']) {
        final r = tester.getRect(find.text(text));
        expect(screen.contains(r.topLeft) && screen.contains(r.bottomRight), isTrue, reason: '$text at $r');
      }
      expect(find.byTooltip('Mailbox'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
