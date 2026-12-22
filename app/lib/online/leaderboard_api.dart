import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import 'board_config.dart';
import 'studio_mail.dart';

/// The leaderboards everyone competes on.
enum Board {
  week('This week', 'points'),
  stars('Stars', 'stars'),
  classic('Classic', 'points'),
  medals('Medals', 'medal points');

  const Board(this.label, this.unit);
  final String label;

  /// What the number counts.
  final String unit;
}

/// One row of a leaderboard.
class BoardEntry {
  const BoardEntry({
    required this.rank,
    required this.name,
    required this.avatar,
    this.medals = '',
    this.levels = 0,
    this.stars = 0,
    this.best = 0,
    this.bot = false,
    required this.value,
  });

  /// A game character, not a person (online/crew.dart). Always labelled.
  final bool bot;
  final int rank;
  final String name;

  /// The player's built character (a saved AvatarLook, e.g. "@0a5…").
  final String avatar;

  /// Their medals, one tier digit per MedalKind (medals.dart).
  final String medals;

  /// A few numbers for their profile card.
  final int levels;
  final int stars;
  final int best;

  final int value;

  BoardEntry withRank(int rank) => BoardEntry(
        rank: rank,
        name: name,
        avatar: avatar,
        medals: medals,
        levels: levels,
        stars: stars,
        best: best,
        bot: bot,
        value: value,
      );

  factory BoardEntry.fromJson(Map<String, dynamic> j) => BoardEntry(
        rank: (j['rank'] as num).toInt(),
        name: j['name'] as String,
        avatar: (j['avatar'] as String?) ?? 'cat',
        medals: (j['medals'] as String?) ?? '',
        levels: (j['levels'] as num?)?.toInt() ?? 0,
        stars: (j['stars'] as num?)?.toInt() ?? 0,
        best: (j['best'] as num?)?.toInt() ?? 0,
        value: (j['value'] as num).toInt(),
      );
}

/// Where the player stands on a board, and who is just above them.
class MyRank {
  const MyRank({this.rank, this.value = 0, this.aheadName, this.aheadValue});
  final int? rank;
  final int value;
  final String? aheadName;
  final int? aheadValue;
}

/// The player's place in last week's standings (for the weekly prize).
class LastWeek {
  const LastWeek({required this.week, required this.rank, required this.points});
  final int week;
  final int? rank;
  final int points;
}

/// What the player sends: their best numbers so far.
class PlayerStats {
  const PlayerStats({
    required this.stars,
    required this.levels,
    required this.best,
    required this.week,
    required this.weekPoints,
    required this.avatar,
    this.medals = '',
  });
  final int stars;
  final int levels;
  final int best;
  final int week;
  final int weekPoints;
  final String avatar;

  /// One tier digit per medal.
  final String medals;

  @override
  bool operator ==(Object other) =>
      other is PlayerStats &&
      other.stars == stars &&
      other.levels == levels &&
      other.best == best &&
      other.week == week &&
      other.weekPoints == weekPoints &&
      other.avatar == avatar &&
      other.medals == medals;

  @override
  int get hashCode => Object.hash(stars, levels, best, week, weekPoints, avatar, medals);
}

/// Why an online call didn't work.
enum OnlineError {
  /// No internet, or the server didn't answer.
  offline,

  /// Someone already has that name.
  taken,

  /// The name breaks the rules or isn't kind.
  badName,

  /// The saved player is unknown to the server (deleted).
  unknown,
}

class OnlineFailure implements Exception {
  const OnlineFailure(this.error);
  final OnlineError error;
  @override
  String toString() => 'OnlineFailure($error)';
}

/// The leaderboard server. [SupabaseApi] is the real one; [DemoApi] plays
/// pretend for tests and screenshots.
abstract class LeaderboardApi {
  /// Registers a new player. Returns (id, secret) to keep on the device.
  Future<(String, String)> register(String name, String avatar);
  Future<void> rename(String id, String secret, String name);
  Future<void> submit(String id, String secret, PlayerStats stats);
  Future<List<BoardEntry>> top(Board board, {int limit = 50});
  Future<MyRank> myRank(String id, Board board);
  Future<LastWeek?> lastWeek(String id);
  Future<void> report(String id, String secret, String name);
  Future<void> delete(String id, String secret);

  /// Letters from the studio not opened yet, and the game's settings.
  Future<Inbox> inbox(String id, String secret);
  Future<void> openLetter(String id, String secret, int letter);

  /// The real server when it is set up (board_config.dart), else none.
  static LeaderboardApi? fromConfig() =>
      BoardConfig.ready ? SupabaseApi(BoardConfig.url, BoardConfig.key) : null;
}

/// The leaderboard on Supabase: every call is one database function
/// (docs/leaderboard/supabase.sql), so players can't touch the tables.
class SupabaseApi implements LeaderboardApi {
  SupabaseApi(this.url, this.key, {http.Client? client}) : _client = client ?? http.Client();
  final String url;
  final String key;
  final http.Client _client;

  Future<dynamic> _call(String fn, Map<String, Object?> args) async {
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$url/rest/v1/rpc/$fn'),
            headers: {
              'apikey': key,
              // Older "anon" keys are tokens and go here too; the newer
              // "publishable" keys (sb_publishable_…) must not.
              if (key.startsWith('eyJ')) 'Authorization': 'Bearer $key',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(args),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      throw const OnlineFailure(OnlineError.offline);
    }
    if (res.statusCode >= 300) throw const OnlineFailure(OnlineError.offline);
    final body = res.body.isEmpty ? null : jsonDecode(res.body);
    if (body is Map && body['error'] is String) {
      throw OnlineFailure(switch (body['error']) {
        'taken' => OnlineError.taken,
        'bad_name' => OnlineError.badName,
        'unknown' => OnlineError.unknown,
        _ => OnlineError.offline,
      });
    }
    return body;
  }

  @override
  Future<(String, String)> register(String name, String avatar) async {
    final r = await _call('register', {'p_name': name, 'p_avatar': avatar}) as Map;
    return (r['id'] as String, r['secret'] as String);
  }

  @override
  Future<void> rename(String id, String secret, String name) =>
      _call('rename', {'p_id': id, 'p_secret': secret, 'p_name': name});

  @override
  Future<void> submit(String id, String secret, PlayerStats s) => _call('submit', {
        'p_id': id,
        'p_secret': secret,
        'p_stars': s.stars,
        'p_levels': s.levels,
        'p_best': s.best,
        'p_week': s.week,
        'p_week_points': s.weekPoints,
        'p_avatar': s.avatar,
        'p_frame': '', // Frames are gone; the server function still takes one.
        'p_medals': s.medals,
      });

  @override
  Future<List<BoardEntry>> top(Board board, {int limit = 50}) async {
    final rows = await _call('top', {'p_board': board.name, 'p_limit': limit}) as List;
    return [for (final r in rows) BoardEntry.fromJson((r as Map).cast<String, dynamic>())];
  }

  @override
  Future<MyRank> myRank(String id, Board board) async {
    final r = await _call('my_rank', {'p_id': id, 'p_board': board.name}) as Map?;
    if (r == null) return const MyRank();
    return MyRank(
      rank: (r['rank'] as num?)?.toInt(),
      value: (r['value'] as num?)?.toInt() ?? 0,
      aheadName: r['ahead_name'] as String?,
      aheadValue: (r['ahead_value'] as num?)?.toInt(),
    );
  }

  @override
  Future<LastWeek?> lastWeek(String id) async {
    final r = await _call('last_week', {'p_id': id}) as Map?;
    if (r == null) return null;
    return LastWeek(
      week: (r['week'] as num).toInt(),
      rank: (r['rank'] as num?)?.toInt(),
      points: (r['points'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<void> report(String id, String secret, String name) =>
      _call('report', {'p_id': id, 'p_secret': secret, 'p_name': name});

  @override
  Future<void> delete(String id, String secret) => _call('delete_player', {'p_id': id, 'p_secret': secret});

  @override
  Future<Inbox> inbox(String id, String secret) async =>
      Inbox.fromJson((await _call('inbox', {'p_id': id, 'p_secret': secret}) as Map).cast<String, dynamic>());

  @override
  Future<void> openLetter(String id, String secret, int letter) =>
      _call('open_letter', {'p_id': id, 'p_secret': secret, 'p_letter': letter});
}

/// A pretend server with made-up players, kept in memory: tests, developer
/// screenshots, and trying the screens before the real one is set up.
class DemoApi implements LeaderboardApi {
  DemoApi({int seed = 4}) {
    final r = math.Random(seed);
    const names = [
      'FizzyOtter27', 'StarPopper', 'LunaBubbles', 'MintyFox', 'Chainmaster', 'JollyKoala', 'PopQueen',
      'ZippyGecko41', 'SunnyPanda', 'Bubbleboy', 'CosmicDuck', 'PeachyBee', 'TurboSeal', 'MellowOwl',
      'SnowyPuffin', 'LuckyLlama', 'PixelHippo', 'CherryMoose', 'SparklyFrog', 'Bouncy_Bear',
    ];
    const avatars = [
      '~76c1d2717d90', '~f33255756533', '~048023510941', '~57c714505449', '~77645555583a', '~763332406566', '~b7b8c5485327', '~5160a2371716',
      '~65d580883b04', '~94a1b1858a09', '~b06811474d7a', '~336562656532', '~83c292a51b83', '~g0d0d2935887', '~c6a093a18148', '~95a082825347',
    ];
    for (final (i, n) in names.indexed) {
      _players[n] = _Demo(
        n,
        avatars[r.nextInt(avatars.length)],
        stars: 900 - i * 41 - r.nextInt(30),
        best: 42000 - i * 1800 - r.nextInt(900),
        week: 26000 - i * 1200 - r.nextInt(700),
        medals: [for (var k = 0; k < 11; k++) math.max(0, 4 - r.nextInt(5) - i ~/ 6)].join(),
      );
    }
  }

  final _players = <String, _Demo>{};
  final _ids = <String, String>{};
  var _next = 0;

  /// The current week as the demo sees it (the real server keeps its own).
  int week = 0;

  @override
  Future<(String, String)> register(String name, String avatar) async {
    if (_players.keys.any((n) => n.toLowerCase() == name.toLowerCase())) {
      throw const OnlineFailure(OnlineError.taken);
    }
    final id = 'demo-${_next++}';
    _ids[id] = name;
    _players[name] = _Demo(name, avatar);
    return (id, 'secret');
  }

  _Demo _me(String id) {
    final name = _ids[id];
    if (name == null) throw const OnlineFailure(OnlineError.unknown);
    return _players[name]!;
  }

  @override
  Future<void> rename(String id, String secret, String name) async {
    final me = _me(id);
    if (_players.containsKey(name)) throw const OnlineFailure(OnlineError.taken);
    _players.remove(me.name);
    me.name = name;
    _players[name] = me;
    _ids[id] = name;
  }

  @override
  Future<void> submit(String id, String secret, PlayerStats s) async {
    final me = _me(id)
      ..avatar = s.avatar
      ..medals = s.medals
      ..levels = s.levels;
    me.stars = math.max(me.stars, s.stars);
    me.best = math.max(me.best, s.best);
    me.week = math.max(me.week, s.weekPoints);
  }

  int _value(_Demo p, Board b) => switch (b) {
        Board.week => p.week,
        Board.stars => p.stars,
        Board.classic => p.best,
        Board.medals => [for (final c in p.medals.split('')) int.tryParse(c) ?? 0].fold(0, (a, b) => a + b),
      };

  List<_Demo> _sorted(Board b) =>
      [..._players.values.where((p) => _value(p, b) > 0)]..sort((a, c) => _value(c, b) - _value(a, b));

  @override
  Future<List<BoardEntry>> top(Board board, {int limit = 50}) async => [
        for (final (i, p) in _sorted(board).take(limit).indexed)
          BoardEntry(
            rank: i + 1,
            name: p.name,
            avatar: p.avatar,
            medals: p.medals,
            levels: p.levels > 0 ? p.levels : p.stars ~/ 2,
            stars: p.stars,
            best: p.best,
            value: _value(p, board),
          ),
      ];

  @override
  Future<MyRank> myRank(String id, Board board) async {
    final me = _me(id);
    final sorted = _sorted(board);
    final i = sorted.indexOf(me);
    if (i < 0) return const MyRank();
    final ahead = i > 0 ? sorted[i - 1] : null;
    return MyRank(rank: i + 1, value: _value(me, board), aheadName: ahead?.name, aheadValue: ahead == null ? null : _value(ahead, board));
  }

  /// Last week's result to hand out, for trying the prize card.
  LastWeek? lastWeekResult;

  @override
  Future<LastWeek?> lastWeek(String id) async => lastWeekResult;

  @override
  Future<void> report(String id, String secret, String name) async {}

  @override
  Future<void> delete(String id, String secret) async {
    final name = _ids.remove(id);
    _players.remove(name);
  }

  /// Letters waiting for everyone, and the settings, for trying them.
  final letters = <Letter>[];
  GameSettings settings = const GameSettings();

  @override
  Future<Inbox> inbox(String id, String secret) async => Inbox(name: _me(id).name, settings: settings, letters: [...letters]);

  @override
  Future<void> openLetter(String id, String secret, int letter) async => letters.removeWhere((l) => l.id == letter);
}

class _Demo {
  _Demo(this.name, this.avatar, {this.stars = 0, this.best = 0, this.week = 0, this.medals = ''});
  String name;
  String avatar;
  String medals;
  int levels = 0;
  int stars;
  int best;
  int week;
}
