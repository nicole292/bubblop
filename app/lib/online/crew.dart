import 'dart:math' as math;

import '../progress/daily.dart';
import 'leaderboard_api.dart';

/// The Bubblop crew: game characters to race on the leaderboards until
/// enough people play. They are not real players and are never shown as
/// ones: every row and card says BOT, they win no prizes, and they leave
/// once [realPlayersNeeded] people are on a board.
abstract final class Crew {
  static const realPlayersNeeded = 25;

  static const _names = [
    'FizzyOtter', 'MintyFox', 'JollyKoala', 'ZippyGecko', 'SunnyPanda', 'CosmicDuck', 'PeachyBee', 'TurboSeal',
    'MellowOwl', 'SnowyPuffin', 'LuckyLlama', 'PixelHippo', 'CherryMoose', 'SparklyFrog', 'BouncyBear', 'SugarBunny',
    'CometTiger', 'BubblyWhale', 'HappyPenguin', 'RainbowKitty', 'FizzyFrog', 'MintyMoose', 'SunnySeal', 'PixelPanda',
  ];
  static const _avatars = [
    '~76c1d2717d90', '~f33255756533', '~048023510941', '~57c714505449', '~77645555583a', '~763332406566',
    '~b7b8c5485327', '~5160a2371716', '~65d580883b04', '~94a1b1858a09', '~b06811474d7a', '~336562656532',
    '~83c292a51b83', '~g0d0d2935887', '~c6a093a18148', '~95a082825347',
  ];
  static const _frames = ['', 'gold', '', 'ice', '', 'candy', '', '', 'stars', '', 'flowers', ''];

  static int get count => _names.length;

  /// Everyone's numbers on [board]. They range from easy to beat to a real
  /// challenge; the week's points grow day by day, and differ each week.
  static List<BoardEntry> entries(Board board, DateTime now) {
    final week = weekNumber(now);
    final day = (dayNumber(now) + 3) % 7; // 0 on Monday
    final played = (day + now.hour / 24) / 7;
    return [
      for (var i = 0; i < _names.length; i++)
        () {
          // 0 for the best of them, 1 for the newest.
          final p = i / (_names.length - 1);
          final r = math.Random(week * 97 + i);
          final stars = (620 * math.pow(1 - p, 2) + 5).round();
          final best = (24000 * math.pow(1 - p, 1.6) + 350).round();
          final points = ((19000 * math.pow(1 - p, 1.7) + 400) * (0.75 + r.nextDouble() * 0.5) * played).round();
          final tier = math.Random(i * 31 + 5);
          final medals = [for (var k = 0; k < 11; k++) math.max(0, ((1 - p) * 4).round() - tier.nextInt(4))];
          return BoardEntry(
            rank: 0,
            name: _names[i],
            avatar: _avatars[i % _avatars.length],
            frame: _frames[i % _frames.length],
            medals: medals.join(),
            levels: math.max(2, (stars / 2.4).round()),
            stars: stars,
            best: best,
            bot: true,
            value: switch (board) {
              Board.week => points,
              Board.stars => stars,
              Board.classic => best,
              Board.medals => medals.fold(0, (a, b) => a + b),
            },
          );
        }(),
    ];
  }

  /// [real] with the crew mixed in and everyone ranked again; just [real]
  /// once there are enough people.
  static List<BoardEntry> join(List<BoardEntry> real, Board board, DateTime now) {
    if (real.length >= realPlayersNeeded) return real;
    final taken = {for (final e in real) e.name.toLowerCase()};
    final all = [
      ...real,
      for (final e in entries(board, now))
        if (e.value > 0 && !taken.contains(e.name.toLowerCase())) e,
    ]..sort((a, b) => a.value != b.value ? b.value - a.value : (a.bot ? 1 : 0) - (b.bot ? 1 : 0));
    return [for (final (i, e) in all.indexed) e.withRank(i + 1)];
  }
}
