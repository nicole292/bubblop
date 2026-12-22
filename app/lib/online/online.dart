import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../progress/daily.dart';
import '../progress/medals.dart';
import '../progress/progress.dart';
import '../services/settings.dart';
import 'crew.dart';
import 'leaderboard_api.dart';
import 'names.dart';
import 'studio_mail.dart';

/// The player's name and picture, and everything to do with the
/// leaderboards: signing up with a name (no email, no password), sending
/// the player's numbers after they change, reading the boards, and the
/// weekly prize for last week's top 10.
///
/// Works offline: the name is kept on the device and the player is signed
/// up the next time the server answers. Without a server ([api] null) the
/// name is still kept and the boards say they are coming soon.
class Online extends ChangeNotifier {
  Online._(this._prefs, this.api) {
    final prefs = _prefs;
    if (prefs == null) return;
    _name = prefs.getString(_nameKey);
    _avatar = prefs.getString(_avatarKey) ?? 'cat';
    _id = prefs.getString(_idKey);
    _secret = prefs.getString(_secretKey);
    _prizeWeek = prefs.getInt(_prizeWeekKey);
    _renameLater = prefs.getBool(_renameKey) ?? false;
    _opened.addAll((prefs.getStringList(_openedKey) ?? const []).map(int.tryParse).whereType<int>());
    try {
      final saved = prefs.getString(_settingsKey);
      if (saved != null) _game = GameSettings.fromJson((jsonDecode(saved) as Map).cast<String, dynamic>());
    } catch (e) {
      debugPrint('Saved game settings unreadable: $e');
    }
    try {
      _mail.addAll([for (final l in prefs.getStringList(_mailKey) ?? const <String>[]) Letter.fromJson((jsonDecode(l) as Map).cast<String, dynamic>())]);
    } catch (e) {
      debugPrint('Saved letters unreadable: $e');
    }
  }

  static const _nameKey = 'online.name';
  static const _avatarKey = 'online.avatar';
  static const _idKey = 'online.id';
  static const _secretKey = 'online.secret';
  static const _prizeWeekKey = 'online.prizeWeek';
  static const _renameKey = 'online.renameLater';
  static const _openedKey = 'online.letters';
  static const _mailKey = 'online.mailbox';
  static const _settingsKey = 'online.settings';

  final SharedPreferences? _prefs;

  /// The leaderboard server, or null when none is set up.
  final LeaderboardApi? api;

  static Future<Online> load({LeaderboardApi? api}) async {
    try {
      return Online._(await SharedPreferences.getInstance(), api);
    } catch (e) {
      debugPrint('Online storage unavailable: $e');
      return Online._(null, api);
    }
  }

  /// Kept in memory only (tests and developer screenshot runs).
  factory Online.memory({LeaderboardApi? api, String? name}) => Online._(null, api).._name = name;

  String? _name;
  String _avatar = 'cat';
  String? _id;
  String? _secret;
  int? _prizeWeek;
  int? _pendingWeek;

  /// The name was changed without internet; the server still has the old one.
  bool _renameLater = false;

  /// The server said the name is taken (found when signing up later, after
  /// it was chosen offline): ask for another.
  bool nameTaken = false;

  String? get name => _name;
  bool get hasName => _name != null;
  String get avatar => _avatar;
  bool get signedUp => _id != null;
  bool get available => api != null;

  void _save() {
    final prefs = _prefs;
    if (prefs == null) return;
    _name == null ? prefs.remove(_nameKey) : prefs.setString(_nameKey, _name!);
    prefs.setString(_avatarKey, _avatar);
    _id == null ? prefs.remove(_idKey) : prefs.setString(_idKey, _id!);
    _secret == null ? prefs.remove(_secretKey) : prefs.setString(_secretKey, _secret!);
    if (_prizeWeek case final w?) prefs.setInt(_prizeWeekKey, w);
    prefs.setBool(_renameKey, _renameLater);
    prefs.setStringList(_openedKey, [for (final l in _opened) '$l']);
  }

  /// Chooses (or changes) the player's name. Returns what went wrong, or
  /// null when it is set. Offline, the name is kept and sent later.
  Future<OnlineError?> setName(String name) async {
    name = name.trim();
    var later = false;
    if (PlayerNames.problem(name) != null) return OnlineError.badName;
    final api = this.api;
    if (api != null) {
      try {
        if (_id != null) {
          await api.rename(_id!, _secret!, name);
        } else {
          final (id, secret) = await api.register(name, _avatar);
          _id = id;
          _secret = secret;
        }
      } on OnlineFailure catch (f) {
        if (f.error == OnlineError.unknown) {
          // The server forgot this player: sign up again with the new name.
          _id = _secret = null;
          return setName(name);
        }
        if (f.error != OnlineError.offline) return f.error;
        later = _id != null;
      }
    }
    _name = name;
    _renameLater = later;
    nameTaken = false;
    _lastSent = null;
    _save();
    notifyListeners();
    return null;
  }

  /// Chooses the player's picture (a piece shape's name).
  void setAvatar(String avatar) {
    _avatar = avatar;
    _save();
    notifyListeners();
  }

  // --- Sending numbers ---------------------------------------------------------

  PlayerStats? _lastSent;
  Timer? _debounce;
  bool _syncing = false;

  /// The numbers the boards show, from the player's progress.
  static PlayerStats statsOf(Progress progress, Settings settings, String avatar, DateTime now) => PlayerStats(
        stars: progress.totalStars,
        levels: progress.completedCount,
        best: settings.best,
        week: weekNumber(now),
        weekPoints: progress.weekPoints(now),
        avatar: avatar,
        medals: MedalCode.encode(progress.medals),
      );

  /// Sends the player's numbers a moment after they change.
  void watch(Progress progress, Settings settings) {
    _progress = progress;
    _settings = settings;
    progress.coinBoost = _boostAt;
    progress.sale = (now) => _game.saleAt(now);
    void later() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(seconds: 3), () => sync(progress, settings));
    }

    progress.addListener(later);
    settings.addListener(later);
    addListener(later);
    later();
  }

  Progress? _progress;
  Settings? _settings;

  /// Sends the numbers now (before reading the boards).
  Future<void> syncNow() async {
    final p = _progress, s = _settings;
    if (p != null && s != null) await sync(p, s);
  }

  /// Signs up if needed, then sends the numbers if they changed.
  Future<void> sync(Progress progress, Settings settings) async {
    final api = this.api;
    final name = _name;
    if (api == null || name == null || _syncing) return;
    _syncing = true;
    try {
      if (_id == null) {
        try {
          final (id, secret) = await api.register(name, _avatar);
          _id = id;
          _secret = secret;
          _save();
        } on OnlineFailure catch (f) {
          if (f.error == OnlineError.taken || f.error == OnlineError.badName) {
            nameTaken = true;
            notifyListeners();
          }
          return;
        }
      }
      if (_renameLater) {
        try {
          await api.rename(_id!, _secret!, name);
          _renameLater = false;
          _save();
        } on OnlineFailure catch (f) {
          if (f.error == OnlineError.taken || f.error == OnlineError.badName) {
            nameTaken = true;
            notifyListeners();
          }
          if (f.error == OnlineError.unknown) {
            _id = _secret = null;
            _save();
          }
          return;
        }
      }
      final stats = statsOf(progress, settings, _avatar, DateTime.now());
      if (stats == _lastSent) return;
      try {
        await api.submit(_id!, _secret!, stats);
        _lastSent = stats;
      } on OnlineFailure catch (f) {
        if (f.error == OnlineError.unknown) {
          _id = _secret = null;
          _save();
        }
      }
    } finally {
      _syncing = false;
    }
  }

  // --- Reading the boards --------------------------------------------------------

  Future<List<BoardEntry>> top(Board board) => api!.top(board);

  Future<MyRank> myRank(Board board) async {
    final id = _id;
    if (api == null || id == null) return const MyRank();
    return api!.myRank(id, board);
  }

  /// What the Ranks screen shows: the board, with the Bubblop crew (marked
  /// as bots) joining in while few people play, and the player's place on
  /// it. Works without a server too, against the crew alone.
  Future<(List<BoardEntry>, MyRank)> standings(Board board, {DateTime? now}) async {
    final time = now ?? DateTime.now();
    final List<BoardEntry> real;
    var mine = const MyRank();
    if (available) {
      real = await top(board);
      mine = await myRank(board);
      if (real.length >= Crew.realPlayersNeeded) return (real, mine);
    } else {
      final me = _myEntry(board, time);
      real = [?me];
    }
    final all = _game.crew ? Crew.join(real, board, time) : real;
    final i = all.indexWhere((e) => !e.bot && e.name == _name);
    if (i < 0) return (all, mine);
    final ahead = i > 0 ? all[i - 1] : null;
    return (all, MyRank(rank: i + 1, value: all[i].value, aheadName: ahead?.name, aheadValue: ahead?.value));
  }

  /// The player's own row, from the numbers on this device (null before
  /// they have any on [board]).
  BoardEntry? _myEntry(Board board, DateTime now) {
    final p = _progress, s = _settings, name = _name;
    if (p == null || s == null || name == null) return null;
    final stats = statsOf(p, s, _avatar, now);
    final value = switch (board) {
      Board.week => stats.weekPoints,
      Board.stars => stats.stars,
      Board.classic => stats.best,
      Board.medals => p.medalPoints,
    };
    if (value <= 0) return null;
    return BoardEntry(
      rank: 1,
      name: name,
      avatar: _avatar,
      medals: stats.medals,
      levels: stats.levels,
      stars: stats.stars,
      best: stats.best,
      value: value,
    );
  }

  /// Reports another player's name as unkind. Three reports hide it until
  /// it is checked.
  Future<void> report(String name) async {
    final id = _id;
    if (api == null || id == null) return;
    await api!.report(id, _secret!, name);
  }

  /// Removes the player from the leaderboards and forgets the name (the
  /// game asks for a new one).
  Future<bool> deleteMe() async {
    final id = _id;
    if (id != null && api != null) {
      try {
        await api!.delete(id, _secret!);
      } on OnlineFailure catch (f) {
        if (f.error == OnlineError.offline) return false;
      }
    }
    _id = _secret = _name = null;
    _renameLater = false;
    _lastSent = null;
    _save();
    notifyListeners();
    return true;
  }

  /// [deleteMe], and forgets the picture and prizes too (Delete my data).
  /// Returns false, changing nothing, when the server can't be reached.
  Future<bool> eraseAll() async {
    if (!await deleteMe()) return false;
    _avatar = 'cat';
    _prizeWeek = _pendingWeek = null;
    nameTaken = false;
    _opened.clear();
    _mail.clear();
    _prefs?.remove(_mailKey);
    _game = const GameSettings();
    _lastLook = null;
    _prefs?.remove(_prizeWeekKey);
    _prefs?.remove(_settingsKey);
    _save();
    notifyListeners();
    return true;
  }

  // --- Letters and settings from the studio -----------------------------------------

  GameSettings _game = const GameSettings();
  final _opened = <int>{};
  DateTime? _lastLook;

  /// The letters opened so far, newest first, to read again.
  List<Letter> get mail => List.unmodifiable(_mail);
  final _mail = <Letter>[];
  static const _mailKept = 30;

  /// A newer version of the game is in this phone's store.
  bool get updateReady => _game.updateReady;

  /// Percent off in the shop right now, and until when.
  (int, DateTime)? sale(DateTime now) => _game.saleAt(now) > 0 ? (_game.sale, _game.saleEnds!) : null;

  int _boostAt(DateTime now) => _game.boostAt(now);

  /// How many times the usual level coins right now, and until when.
  (int, DateTime)? boost(DateTime now) => _boostAt(now) > 1 ? (_game.boost, _game.boostEnds!) : null;

  /// New letters from the studio, looked for at most every few minutes; also
  /// brings in the game's settings. Nothing without internet.
  Future<List<Letter>> newLetters({DateTime? now}) async {
    final api = this.api, id = _id, secret = _secret, time = now ?? DateTime.now();
    if (api == null || id == null || secret == null) return const [];
    if (_lastLook != null && time.difference(_lastLook!).inMinutes.abs() < 3) return const [];
    final before = _name;
    final Inbox inbox;
    try {
      inbox = await api.inbox(id, secret);
    } on OnlineFailure {
      return const [];
    }
    if (id != _id) return const []; // Deleted meanwhile.
    _lastLook = time;
    _game = inbox.settings;
    _prefs?.setString(_settingsKey, jsonEncode(_game.toJson()));
    final name = inbox.name;
    // Not when the player changed it themselves just now.
    if (name != null && !_renameLater && _name == before) _name = name;
    _save();
    notifyListeners();
    final letters = <Letter>[];
    for (final letter in inbox.letters) {
      // Opened here, but the server never heard (no internet then).
      if (_opened.contains(letter.id)) {
        unawaited(_tellOpened(letter.id));
      } else if (letter.isForMe) {
        letters.add(letter);
      }
    }
    return letters;
  }

  /// Marks [letter] opened and gives what's in it, once.
  void open(Letter letter, Progress progress) {
    if (!_opened.add(letter.id)) return;
    _mail.insert(0, letter);
    if (_mail.length > _mailKept) _mail.removeRange(_mailKept, _mail.length);
    _prefs?.setStringList(_mailKey, [for (final l in _mail) jsonEncode(l.toJson())]);
    _save();
    notifyListeners();
    if (letter.hasGift) progress.receive(coins: letter.coins, item: letter.item, count: letter.count);
    unawaited(_tellOpened(letter.id));
  }

  Future<void> _tellOpened(int letter) async {
    final id = _id, secret = _secret;
    if (api == null || id == null || secret == null) return;
    try {
      await api!.openLetter(id, secret, letter);
    } on OnlineFailure catch (f) {
      debugPrint('Letter $letter: $f');
    }
  }

  // --- Weekly prize ------------------------------------------------------------------

  /// Coins for finishing last week in [rank] place (top 10 only).
  int prizeFor(int rank) => switch (rank) {
        < 1 => 0,
        <= 3 => _game.prizes[rank - 1],
        <= 10 => _game.prizes[3],
        _ => 0,
      };

  /// The prizes for 1st, 2nd, 3rd and 4th–10th place.
  List<int> get prizes => _game.prizes;

  /// Last week's place, when it won a prize not yet given: (rank, coins).
  Future<(int, int)?> pendingPrize() async {
    final id = _id;
    if (api == null || id == null) return null;
    try {
      final last = await api!.lastWeek(id);
      final rank = last?.rank;
      if (last == null || rank == null || last.week == _prizeWeek) return null;
      final coins = prizeFor(rank);
      if (coins == 0) return null;
      _pendingWeek = last.week;
      return (rank, coins);
    } on OnlineFailure {
      return null;
    }
  }

  /// Gives last week's prize, once.
  void claimPrize(Progress progress, int coins) {
    _prizeWeek = _pendingWeek ?? weekNumber(DateTime.now()) - 1;
    progress.earn(coins);
    progress.recordWeeklyTop10();
    _save();
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
