import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/progress/medals.dart';
import 'package:project_pop/progress/progress.dart';
import 'package:project_pop/ui/avatar_maker.dart';
import 'package:project_pop/ui/characters.dart';

void main() {
  group('Blop look', () {
    test('every look survives saving and loading, within the server limit', () {
      final r = math.Random(1);
      for (var i = 0; i < 200; i++) {
        final look = AvatarLook.random(r);
        final code = look.encode();
        expect(code.length, lessThanOrEqualTo(20), reason: code);
        expect(AvatarLook.parse(code), look);
      }
      final last = AvatarLook.parse('~${List.filled(12, 'z').join()}');
      expect(last.skin, Skin.values.first, reason: 'unknown letters fall back to the first option');
    });

    test('old saves become Blops, keeping what they can', () {
      final fox = AvatarLook.parse('fox:00b06');
      expect(fox.topper, Topper.cat);
      expect(fox.hat, Hat.values[11]);
      expect(AvatarLook.parse('nonsense!').topper, Topper.cat);
      // An earlier built face: gold skin, bunny ears, hearts eyes, crown.
      final face = AvatarLook.parse('@e040090000e00');
      expect(face.skin, Skin.gold);
      expect(face.topper, Topper.bunny);
      expect(face.eyes, EyeStyle.hearts);
      expect(face.hat, Hat.crown);
    });

    test('basic parts are free, the awesome ones cost coins', () {
      for (final values in AvatarLook.slots) {
        expect(values.first.price, 0, reason: '${values.first.runtimeType} needs a free first option');
        expect(values.where((p) => p.price == 0).length, greaterThan(1));
      }
      final look = const AvatarLook().withPart(Hat.crown).withPart(Skin.rainbow);
      expect(look.paidParts.toSet(), {Hat.crown, Skin.rainbow});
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
      expect(code.length, MedalKind.values.length + 1, reason: 'the retired medal keeps its place');
      expect(MedalCode.decode(code), tiers);
      expect(MedalCode.points(tiers), tiers.values.fold<int>(0, (a, t) => a + t.points));
      expect(MedalCode.best(tiers, count: 2).first.$2, MedalTier.diamond);
      expect(MedalCode.decode('9x').values.first, MedalTier.diamond, reason: 'bad digits are clamped');
    });

    test('a save from before Fever was removed keeps its other medals', () {
      final old = MedalCode.decode('10000000243');
      expect(old[MedalKind.streak], MedalTier.bronze);
      expect(old[MedalKind.clean], MedalTier.silver);
      expect(old[MedalKind.collector], MedalTier.gold);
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
