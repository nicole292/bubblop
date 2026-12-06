import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/progress/medals.dart';
import 'package:project_pop/progress/progress.dart';
import 'package:project_pop/ui/characters.dart';

void main() {
  group('character look', () {
    test('every look survives saving and loading, within the server limit', () {
      for (final c in Character.values) {
        final look = Look(c, fur: Fur.values.last, eyes: Eyes.values.last, hat: Hat.values.last, extra: Extra.values.last, backdrop: Backdrop.values.last);
        final code = look.encode();
        expect(code.length, lessThanOrEqualTo(20), reason: code);
        expect(Look.parse(code), look);
      }
      expect(Look.parse('fox').character, Character.fox, reason: 'old saves are just a name');
      expect(Look.parse('nonsense!').character, Character.cat);
    });

    test('basic parts are free, the awesome ones cost coins', () {
      expect(Fur.natural.price, 0);
      expect(Hat.crown.price, greaterThan(0));
      final look = Look.parse('cat').copyWith(hat: Hat.crown, fur: Fur.rainbow);
      expect(look.paidParts.toSet(), {Hat.crown, Fur.rainbow});
    });
  });

  group('medals', () {
    test('tiers go up as the numbers grow', () {
      final k = MedalKind.streak;
      expect(k.tierFor(0), MedalTier.none);
      expect(k.tierFor(k.targets[0]), MedalTier.bronze);
      expect(k.tierFor(k.targets[3] * 2), MedalTier.diamond);
      expect(k.nextTarget(MedalTier.diamond), isNull);
    });

    test('codes round-trip and count points', () {
      final tiers = {for (final k in MedalKind.values) k: MedalTier.values[k.index % 5]};
      final code = MedalCode.encode(tiers);
      expect(code.length, MedalKind.values.length);
      expect(MedalCode.decode(code), tiers);
      expect(MedalCode.points(tiers), tiers.values.fold<int>(0, (a, t) => a + t.points));
      expect(MedalCode.best(tiers, count: 2).first.$2, MedalTier.diamond);
      expect(MedalCode.decode('9x').values.first, MedalTier.diamond, reason: 'bad digits are clamped');
    });

    test('a winning streak earns Hot streak, and a loss resets it', () {
      final p = Progress.memory();
      for (var l = 1; l <= 3; l++) {
        p.completeLevel(l, score: 100);
      }
      expect(p.winStreak, 3);
      expect(p.medal(MedalKind.streak), MedalTier.bronze);
      expect(p.medalUps.value?.kind, MedalKind.streak);
      p.recordLevelLoss();
      expect(p.winStreak, 0);
      expect(p.medal(MedalKind.streak), MedalTier.bronze, reason: 'medals are kept');
    });
  });
}
