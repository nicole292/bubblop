import '../progress/power_ups.dart';

/// A letter from the studio, written on the control page (docs/studio), with
/// a gift in it or not. Players can't write back.
class Letter {
  const Letter({required this.id, required this.title, this.body = '', this.coins = 0, this.item, this.count = 0});
  final int id;
  final String title;
  final String body;
  final int coins;
  final PowerUp? item;
  final int count;

  bool get hasGift => coins > 0 || (item != null && count > 0);

  factory Letter.fromJson(Map<String, dynamic> j) => Letter(
        id: (j['id'] as num).toInt(),
        title: (j['title'] as String?) ?? '',
        body: (j['body'] as String?) ?? '',
        coins: ((j['coins'] as num?)?.toInt() ?? 0).clamp(0, 10000),
        // One this version doesn't know is left out.
        item: PowerUp.values.where((p) => p.name == j['item']).firstOrNull,
        count: ((j['count'] as num?)?.toInt() ?? 0).clamp(0, 20),
      );
}

/// What the control page can change in the game. Kept on the device, so it
/// holds without internet too.
class GameSettings {
  const GameSettings({this.crew = true, this.boost = 1, this.boostEnds, this.prizes = standardPrizes});

  static const standardPrizes = [500, 300, 200, 100];

  /// Whether the bots join Ranks while few people play.
  final bool crew;

  /// First-time level coins are multiplied by this until [boostEnds].
  final int boost;
  final DateTime? boostEnds;

  /// Coins for last week's 1st, 2nd, 3rd and 4th–10th place.
  final List<int> prizes;

  int boostAt(DateTime now) => boostEnds != null && now.isBefore(boostEnds!) ? boost : 1;

  factory GameSettings.fromJson(Map<String, dynamic> j) {
    final ends = (j['boost_ends'] as num?)?.toInt();
    final prizes = [for (final p in (j['prizes'] as List?) ?? const []) (p as num).toInt().clamp(0, 5000)];
    return GameSettings(
      crew: (j['crew'] as bool?) ?? true,
      boost: ((j['boost'] as num?)?.toInt() ?? 1).clamp(1, 3),
      boostEnds: ends == null ? null : DateTime.fromMillisecondsSinceEpoch(ends * 1000),
      prizes: prizes.length == 4 ? prizes : standardPrizes,
    );
  }

  Map<String, dynamic> toJson() => {
        'crew': crew,
        'boost': boost,
        'boost_ends': boostEnds == null ? null : boostEnds!.millisecondsSinceEpoch ~/ 1000,
        'prizes': prizes,
      };
}

/// What the server answers when the game looks for letters.
class Inbox {
  const Inbox({this.name, this.settings = const GameSettings(), this.letters = const []});

  /// The player's name there (the studio may have changed an unkind one).
  final String? name;
  final GameSettings settings;
  final List<Letter> letters;

  factory Inbox.fromJson(Map<String, dynamic> j) => Inbox(
        name: j['name'] as String?,
        settings: GameSettings.fromJson((j['settings'] as Map?)?.cast<String, dynamic>() ?? const {}),
        letters: [for (final l in (j['letters'] as List?) ?? const []) Letter.fromJson((l as Map).cast<String, dynamic>())],
      );
}
