import 'dart:math' as math;

/// Player names: 3–14 letters, numbers or _, nothing rude. The server
/// checks again (docs/leaderboard/supabase.sql); this check is for instant
/// feedback while typing.
abstract final class PlayerNames {
  static const minLength = 3;
  static const maxLength = 14;

  static final _allowed = RegExp(r'^[A-Za-z0-9_]+$');

  /// Words that can't be part of a name (checked without case, and with
  /// look-alike numbers turned into letters). The server has the full list.
  static const _blocked = [
    'fuck', 'shit', 'bitch', 'cunt', 'dick', 'cock', 'pussy', 'penis', 'vagina', 'sex', 'porn', 'nude',
    'nigg', 'fag', 'retard', 'whore', 'slut', 'rape', 'nazi', 'hitler', 'suicide', 'boob',
    'tits', 'asshole', 'bastard', 'piss', 'wank', 'twat', 'admin', 'moderator', 'bubblop',
  ];

  /// What is wrong with [name], or null when it is fine.
  static String? problem(String name) {
    final n = name.trim();
    if (n.length < minLength) return 'At least $minLength letters';
    if (n.length > maxLength) return 'At most $maxLength letters';
    if (!_allowed.hasMatch(n)) return 'Only letters, numbers and _';
    if (isRude(n)) return 'Please pick a different name';
    return null;
  }

  static bool isRude(String name) {
    final plain = name
        .toLowerCase()
        .replaceAll('0', 'o')
        .replaceAll('1', 'i')
        .replaceAll('3', 'e')
        .replaceAll('4', 'a')
        .replaceAll('5', 's')
        .replaceAll('7', 't')
        .replaceAll('_', '');
    return _blocked.any(plain.contains);
  }

  static const _first = [
    'Bubbly', 'Happy', 'Sunny', 'Lucky', 'Fizzy', 'Jolly', 'Sparkly', 'Bouncy', 'Zippy', 'Cosmic',
    'Sugar', 'Minty', 'Peachy', 'Rainbow', 'Snowy', 'Turbo', 'Pixel', 'Comet', 'Cherry', 'Mellow',
  ];
  static const _second = [
    'Panda', 'Fox', 'Otter', 'Kitty', 'Bunny', 'Koala', 'Penguin', 'Puffin', 'Gecko', 'Duck',
    'Bear', 'Frog', 'Owl', 'Seal', 'Llama', 'Tiger', 'Moose', 'Whale', 'Bee', 'Hippo',
  ];

  /// A friendly random name like "FizzyOtter27" (never a real name).
  static String random(math.Random r) {
    for (;;) {
      final name = '${_first[r.nextInt(_first.length)]}${_second[r.nextInt(_second.length)]}${r.nextInt(90) + 10}';
      if (name.length <= maxLength) return name;
    }
  }
}
