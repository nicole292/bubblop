import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dev/shot_driver.dart';
import 'game/dev_options.dart';
import 'game/palette.dart';
import 'online/leaderboard_api.dart';
import 'online/online.dart';
import 'progress/cosmetics.dart';
import 'progress/power_ups.dart';
import 'progress/progress.dart';
import 'render/piece_art.dart';
import 'services/age_signals.dart';
import 'services/font_licenses.dart';
import 'services/haptics.dart';
import 'services/settings.dart';
import 'services/sfx.dart';
import 'ui/game_screen.dart';
import 'ui/theme_switch.dart';
import 'ui/ui_scale.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  addFontLicenses();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Phone-frame test runs never touch the player's saved progress.
  final settings = DevPhone.enabled ? (Settings.memory()..tutorialDone = true) : await Settings.load();
  final progress = DevPhone.enabled ? Progress.memory() : await Progress.load();
  if (DevPhone.enabled) {
    for (var level = 1; level <= DevOptions.progressLevels; level++) {
      progress.completeLevel(level, score: 1000);
    }
    if (DevOptions.coins > 0) progress.grantCoinsForScreenshots(DevOptions.coins);
    // A best score to measure the Classic results card against.
    if (DevOptions.result == 'classic') settings.recordRound(400);
    for (final entry in DevOptions.stock.split(',').where((e) => e.contains(':'))) {
      final [name, count] = entry.split(':');
      final p = PowerUp.values.where((p) => p.name == name).firstOrNull;
      if (p != null) progress.grantPowerUpsForScreenshots(p, int.tryParse(count) ?? 0);
    }
    settings.theme = ThemeChoice.values.where((t) => t.name == DevOptions.theme).firstOrNull ?? settings.theme;
    for (final id in DevOptions.style.split(',')) {
      final cosmetic = Cosmetics.byId(id);
      if (cosmetic == null) continue;
      progress.buy(cosmetic);
      progress.select(cosmetic);
    }
  }
  // Screenshot runs play against pretend players.
  final online = DevPhone.enabled
      ? Online.memory(api: DevOptions.server ? DemoApi() : null, name: DevOptions.playerName == '-' ? null : DevOptions.playerName)
      : await Online.load(api: LeaderboardApi.fromConfig());
  online.watch(progress, settings);
  await PieceArt.load();
  Palette.setLight(settings.light);
  // The chosen ball set, shape and sky style everything from the first frame.
  Palette.apply(balls: progress.balls, shape: progress.shape, sky: progress.sky);
  final sfx = Sfx(settings);
  await sfx.init();
  final app = PopApp(settings: settings, progress: progress, online: online, sfx: sfx, haptics: Haptics(settings));
  runApp(DevPhone.enabled ? DevPhone(child: app) : app);
  // Once the first frame is up (Play may show its own prompt), and only if
  // the law requires it where the player is (services/age_signals.dart).
  WidgetsBinding.instance.addPostFrameCallback((_) => AgeSignals.checkOnce());
}

class PopApp extends StatelessWidget {
  const PopApp({super.key, required this.settings, required this.progress, required this.online, required this.sfx, required this.haptics});

  final Settings settings;
  final Progress progress;
  final Online online;
  final Sfx sfx;
  final Haptics haptics;

  @override
  Widget build(BuildContext context) {
    return ThemeSwitch(
      settings: settings,
      child: MaterialApp(
        title: 'Bubblop',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.light,
          fontFamily: 'Nunito',
          scaffoldBackgroundColor: Palette.skyTop,
          colorScheme: ColorScheme.fromSeed(seedColor: Palette.accent),
        ),
        home: GameScreen(settings: settings, progress: progress, online: online, sfx: sfx, haptics: haptics),
        // Bigger on tablets and large windows (ui/ui_scale.dart).
        builder: (context, child) => UiScale(child: child!),
      ),
    );
  }
}
