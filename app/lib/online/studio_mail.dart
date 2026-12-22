import 'package:flutter/foundation.dart';

import '../app_info.dart';
import '../progress/power_ups.dart';

/// The name the control page knows this phone by ('' for anything else). The
/// Windows test copy counts as Android, so update messages can be tried there.
String get _phone => switch (defaultTargetPlatform) {
      _ when kIsWeb => '',
      TargetPlatform.android || TargetPlatform.windows => 'android',
      TargetPlatform.iOS => 'ios',
      _ => '',
    };

/// A letter from the studio, written on the control page (docs/studio), with
/// a gift in it or not. Players can't write back.
class Letter {
  const Letter({required this.id, required this.title, this.body = '', this.coins = 0, this.item, this.count = 0, this.build = 0, this.phone = '', this.sent});
  final int id;
  final String title;
  final String body;
  final int coins;
  final PowerUp? item;
  final int count;

  /// For "a new version is ready": that version's build number (else 0), and
  /// the one kind of phone it is for ('' for all).
  final int build;
  final String phone;
  final DateTime? sent;

  bool get isUpdate => build > 0;

  /// Update letters are only for phones that don't have that version yet.
  bool get isForMe => !isUpdate || (build > AppInfo.build && _phone != '' && (phone == '' || phone == _phone));

  bool get hasGift => coins > 0 || (item != null && count > 0);

  factory Letter.fromJson(Map<String, dynamic> j) => Letter(
        id: (j['id'] as num).toInt(),
        title: (j['title'] as String?) ?? '',
        body: (j['body'] as String?) ?? '',
        coins: ((j['coins'] as num?)?.toInt() ?? 0).clamp(0, 10000),
        // One this version doesn't know is left out.
        item: PowerUp.values.where((p) => p.name == j['item']).firstOrNull,
        count: ((j['count'] as num?)?.toInt() ?? 0).clamp(0, 20),
        build: (j['build'] as num?)?.toInt() ?? 0,
        phone: (j['phone'] as String?) ?? '',
        sent: switch (j['sent']) {
          final num s => DateTime.fromMillisecondsSinceEpoch(s.toInt() * 1000),
          _ => null,
        },
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'coins': coins,
        'item': item?.name ?? '',
        'count': count,
        'build': build,
        'phone': phone,
        if (sent != null) 'sent': sent!.millisecondsSinceEpoch ~/ 1000,
      };
}

/// What the control page can change in the game. Kept on the device, so it
/// holds without internet too.
class GameSettings {
  const GameSettings({this.crew = true, this.boost = 1, this.boostEnds, this.sale = 0, this.saleEnds, this.newestAndroid = 0, this.newestIos = 0, this.prizes = standardPrizes});

  static const standardPrizes = [500, 300, 200, 100];

  /// Whether the bots join Ranks while few people play.
  final bool crew;

  /// First-time level coins are multiplied by this until [boostEnds].
  final int boost;
  final DateTime? boostEnds;

  /// Percent off boosters, packs and level skips until [saleEnds].
  final int sale;
  final DateTime? saleEnds;

  /// The newest build told about on the control page, for each kind of phone.
  final int newestAndroid, newestIos;
  bool get updateReady =>
      AppInfo.store != null && switch (_phone) { 'android' => newestAndroid, 'ios' => newestIos, _ => 0 } > AppInfo.build;

  int saleAt(DateTime now) => saleEnds != null && now.isBefore(saleEnds!) ? sale : 0;

  /// Coins for last week's 1st, 2nd, 3rd and 4th–10th place.
  final List<int> prizes;

  int boostAt(DateTime now) => boostEnds != null && now.isBefore(boostEnds!) ? boost : 1;

  factory GameSettings.fromJson(Map<String, dynamic> j) {
    DateTime? time(String key) => switch (j[key]) {
          final num s => DateTime.fromMillisecondsSinceEpoch(s.toInt() * 1000),
          _ => null,
        };
    final prizes = [for (final p in (j['prizes'] as List?) ?? const []) (p as num).toInt().clamp(0, 5000)];
    return GameSettings(
      crew: (j['crew'] as bool?) ?? true,
      boost: ((j['boost'] as num?)?.toInt() ?? 1).clamp(1, 3),
      boostEnds: time('boost_ends'),
      sale: ((j['sale'] as num?)?.toInt() ?? 0).clamp(0, 75),
      saleEnds: time('sale_ends'),
      newestAndroid: (j['newest_android'] as num?)?.toInt() ?? 0,
      newestIos: (j['newest_ios'] as num?)?.toInt() ?? 0,
      prizes: prizes.length == 4 ? prizes : standardPrizes,
    );
  }

  Map<String, dynamic> toJson() => {
        'crew': crew,
        'boost': boost,
        'boost_ends': boostEnds == null ? null : boostEnds!.millisecondsSinceEpoch ~/ 1000,
        'sale': sale,
        'sale_ends': saleEnds == null ? null : saleEnds!.millisecondsSinceEpoch ~/ 1000,
        'newest_android': newestAndroid,
        'newest_ios': newestIos,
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
