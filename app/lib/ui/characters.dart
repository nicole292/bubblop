import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The animals a player can be. All free; what costs coins are the fancy
/// parts in the character builder ([Look]).
enum Character {
  cat('Kitty', Color(0xFFFFB46B), Color(0xFFFFE3C4)),
  dog('Puppy', Color(0xFFD9A066), Color(0xFFFFE9CF)),
  bunny('Bunny', Color(0xFFF4F1F8), Color(0xFFFFD6E8)),
  bear('Bear', Color(0xFFB07A4F), Color(0xFFFFE0B8)),
  frog('Froggy', Color(0xFF7BD66B), Color(0xFFD8F7C9)),
  chick('Chick', Color(0xFFFFD84D), Color(0xFFFFF4C2)),
  panda('Panda', Color(0xFFFFFFFF), Color(0xFFD9F2E3)),
  pig('Piggy', Color(0xFFFFA9C0), Color(0xFFFFE1EA)),
  fox('Fox', Color(0xFFFF8A3D), Color(0xFFFFE0C7)),
  penguin('Penguin', Color(0xFF34405E), Color(0xFFD5EBFF)),
  koala('Koala', Color(0xFFA9B2C3), Color(0xFFE3E9F5)),
  owl('Owl', Color(0xFF9C6B4A), Color(0xFFFFE6C4)),
  ghost('Boo', Color(0xFFFFFFFF), Color(0xFFDCD3FF)),
  alien('Alien', Color(0xFF8BE35A), Color(0xFFE2D4FF)),
  robot('Robo', Color(0xFFB9C4D6), Color(0xFFCFEFFF)),
  dino('Dino', Color(0xFF4FC7B0), Color(0xFFD6F5EE)),
  dragon('Dragon', Color(0xFFE8475A), Color(0xFFFFE0A3)),
  unicorn('Unicorn', Color(0xFFFFFFFF), Color(0xFFFFD9F2));

  const Character(this.label, this.color, this.background);
  final String label;

  /// The face colour, and the soft circle behind it.
  final Color color;
  final Color background;

  /// The character saved under [name]; old saves (shape names) get the cat.
  static Character of(String? name) => values.where((c) => c.name == name).firstOrNull ?? cat;
}

/// How the character looks right now.
enum Expression { happy, sad, wow }

/// One part of the character builder. Each option has a price: 0 is free
/// for everyone, the rest are bought once with coins.
abstract interface class LookPart {
  String get label;
  int get price;
}

/// Fur (or skin) colour: the animal's own, soft pastels, or special
/// finishes.
enum Fur implements LookPart {
  natural('Natural', 0, null),
  cream('Cream', 0, Color(0xFFFFF1D6)),
  peach('Peach', 0, Color(0xFFFFC2A6)),
  mint('Mint', 0, Color(0xFFA8EFCF)),
  sky('Sky', 0, Color(0xFFA9D6FF)),
  lilac('Lilac', 0, Color(0xFFD9C6FF)),
  gold('Gold', 300, Color(0xFFFFCB45)),
  ice('Ice', 350, Color(0xFFBDE8FF)),
  lava('Lava', 400, Color(0xFFFF6A3D)),
  galaxy('Galaxy', 500, Color(0xFF5B3FD9)),
  rainbow('Rainbow', 600, Color(0xFFFF8FB8));

  const Fur(this.label, this.price, this.color);
  @override
  final String label;
  @override
  final int price;
  final Color? color;
}

enum Eyes implements LookPart {
  classic('Smiley', 0),
  dots('Round', 0),
  sparkle('Sparkly', 0),
  wink('Wink', 0),
  sleepy('Sleepy', 0),
  hearts('Hearts', 200),
  stars('Stars', 250),
  swirl('Dizzy', 300);

  const Eyes(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

enum Hat implements LookPart {
  none('None', 0),
  bow('Bow', 0),
  cap('Cap', 0),
  beanie('Beanie', 0),
  party('Party hat', 200),
  flowers('Flowers', 250),
  chef('Chef', 250),
  headphones('Headphones', 300),
  cowboy('Cowboy', 300),
  pirate('Pirate', 350),
  topHat('Top hat', 350),
  wizard('Wizard', 400),
  viking('Viking', 450),
  halo('Halo', 500),
  crown('Crown', 600);

  const Hat(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

enum Extra implements LookPart {
  none('None', 0),
  freckles('Freckles', 0),
  bowTie('Bow tie', 0),
  glasses('Glasses', 150),
  scarf('Scarf', 200),
  mustache('Mustache', 200),
  sunglasses('Shades', 250),
  monocle('Monocle', 300),
  starShades('Star shades', 350),
  medal('Gold medal', 400);

  const Extra(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

enum Backdrop implements LookPart {
  soft('Soft', 0),
  mint('Mint', 0),
  peach('Peach', 0),
  sky('Sky', 0),
  lilac('Lilac', 0),
  sunburst('Sunburst', 200),
  hearts('Hearts', 250),
  confetti('Confetti', 300),
  night('Starry night', 300),
  rainbow('Rainbow', 400),
  galaxy('Galaxy', 500);

  const Backdrop(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

/// A built character: an animal and the parts chosen for it. Saved (and
/// sent to the leaderboard) as a short text like "fox:3a102": the animal,
/// then one letter per part.
@immutable
class Look {
  const Look(
    this.character, {
    this.fur = Fur.natural,
    this.eyes = Eyes.classic,
    this.hat = Hat.none,
    this.extra = Extra.none,
    this.backdrop = Backdrop.soft,
  });

  final Character character;
  final Fur fur;
  final Eyes eyes;
  final Hat hat;
  final Extra extra;
  final Backdrop backdrop;

  static const _digits = '0123456789abcdefghijklmnopqrstuvwxyz';

  /// Reads a saved look; anything unknown falls back to the cat with
  /// nothing on.
  static Look parse(String? text) {
    final s = text ?? '';
    final i = s.indexOf(':');
    final character = Character.of(i < 0 ? s : s.substring(0, i));
    if (i < 0) return Look(character);
    final code = s.substring(i + 1);
    T at<T>(List<T> values, int k) {
      if (k >= code.length) return values.first;
      final n = _digits.indexOf(code[k]);
      return n >= 0 && n < values.length ? values[n] : values.first;
    }

    return Look(
      character,
      fur: at(Fur.values, 0),
      eyes: at(Eyes.values, 1),
      hat: at(Hat.values, 2),
      extra: at(Extra.values, 3),
      backdrop: at(Backdrop.values, 4),
    );
  }

  /// The saved form: just the animal when nothing is changed.
  String encode() {
    final parts = [fur.index, eyes.index, hat.index, extra.index, backdrop.index];
    if (parts.every((p) => p == 0)) return character.name;
    return '${character.name}:${parts.map((p) => _digits[p]).join()}';
  }

  Look copyWith({Character? character, Fur? fur, Eyes? eyes, Hat? hat, Extra? extra, Backdrop? backdrop}) => Look(
        character ?? this.character,
        fur: fur ?? this.fur,
        eyes: eyes ?? this.eyes,
        hat: hat ?? this.hat,
        extra: extra ?? this.extra,
        backdrop: backdrop ?? this.backdrop,
      );

  /// The parts that cost coins.
  List<LookPart> get paidParts => <LookPart>[fur, eyes, hat, extra, backdrop].where((p) => p.price > 0).toList();

  @override
  bool operator ==(Object other) => other is Look && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}

/// The id a bought part is saved under (Progress.ownsItem).
String lookPartId(LookPart p) => 'look.${p.runtimeType.toString().toLowerCase()}.${(p as Enum).name}';

const _ink = Color(0xFF2B2340);

/// Draws characters, in layers so the board's character pieces can put
/// their shaded ball between them: [behind] (ears, horns, mane), the head,
/// then [front] (markings, eyes, mouth, nose, hat, extras).
abstract final class CharacterArt {

  static void _sparkle(Canvas canvas, Offset at, double s, Paint paint) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4;
      final d = i.isEven ? s : s * 0.3;
      final p = at + Offset(math.cos(a) * d, math.sin(a) * d);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  static Path _heart(Offset at, double s) {
    final p = Path()..moveTo(at.dx, at.dy + s * 0.9);
    p.cubicTo(at.dx - s * 1.3, at.dy, at.dx - s * 0.6, at.dy - s * 1.1, at.dx, at.dy - s * 0.35);
    p.cubicTo(at.dx + s * 0.6, at.dy - s * 1.1, at.dx + s * 1.3, at.dy, at.dx, at.dy + s * 0.9);
    return p..close();
  }

  static Path _star(Offset at, double s) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final d = i.isEven ? s : s * 0.45;
      final q = at + Offset(math.cos(a) * d, math.sin(a) * d);
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    return p..close();
  }

  /// Freckles, glasses, a bow tie… for a head of radius [r] at [c], with
  /// the eyes at ±[eyeX], [eyeY] from [c].
  static void drawExtra(Canvas canvas, Offset c, double r, Extra extra, double eyeX, double eyeY) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (extra) {
      case Extra.none:
        return;
      case Extra.freckles:
        final dot = Paint()..color = const Color(0x99A0522D);
        for (final side in [-1.0, 1.0]) {
          for (final (dx, dy) in const [(0.5, 0.1), (0.62, 0.16), (0.55, 0.24), (0.7, 0.07)]) {
            canvas.drawCircle(c + Offset(side * r * dx, r * dy), r * 0.03, dot);
          }
        }
      case Extra.bowTie || Extra.medal || Extra.scarf:
        final y = c.dy + r * 0.95;
        if (extra == Extra.scarf) {
          final band = RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(c.dx, y - r * 0.08), width: r * 1.7, height: r * 0.34), Radius.circular(r * 0.17));
          canvas.drawRRect(band, Paint()..color = const Color(0xFFE8344E));
          for (var i = -3; i <= 3; i++) {
            canvas.drawLine(Offset(c.dx + i * r * 0.22, y - r * 0.24), Offset(c.dx + i * r * 0.22 + r * 0.08, y + r * 0.08),
                stroke
                  ..strokeWidth = r * 0.05
                  ..color = Colors.white.withValues(alpha: 0.6));
          }
          canvas.drawRRect(
              RRect.fromRectAndRadius(Rect.fromLTWH(c.dx + r * 0.35, y - r * 0.05, r * 0.26, r * 0.5), Radius.circular(r * 0.08)),
              Paint()..color = const Color(0xFFC81E3A));
        } else if (extra == Extra.bowTie) {
          final bow = Paint()..color = const Color(0xFF7B5CFF);
          canvas.drawPath(
            Path()
              ..moveTo(c.dx, y)
              ..lineTo(c.dx - r * 0.34, y - r * 0.18)
              ..lineTo(c.dx - r * 0.34, y + r * 0.18)
              ..close()
              ..moveTo(c.dx, y)
              ..lineTo(c.dx + r * 0.34, y - r * 0.18)
              ..lineTo(c.dx + r * 0.34, y + r * 0.18)
              ..close(),
            bow,
          );
          canvas.drawCircle(Offset(c.dx, y), r * 0.09, Paint()..color = const Color(0xFF5B3FD9));
        } else {
          // A gold medal on a ribbon.
          canvas.drawPath(
            Path()
              ..moveTo(c.dx - r * 0.3, y - r * 0.2)
              ..lineTo(c.dx, y + r * 0.1)
              ..lineTo(c.dx + r * 0.3, y - r * 0.2),
            stroke
              ..strokeWidth = r * 0.12
              ..color = const Color(0xFF3FA9F5),
          );
          final m = Offset(c.dx, y + r * 0.22);
          canvas.drawCircle(m, r * 0.2, Paint()..color = const Color(0xFFFFC21A));
          canvas.drawCircle(
              m,
              r * 0.2,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = r * 0.04
                ..color = const Color(0xFFB87800));
          canvas.drawPath(_star(m, r * 0.1), Paint()..color = Colors.white);
        }
      case Extra.glasses || Extra.sunglasses || Extra.monocle || Extra.starShades:
        final rim = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.06
          ..color = extra == Extra.starShades ? const Color(0xFFFF4D9A) : _ink;
        final lens = r * 0.24;
        for (final side in [-1.0, 1.0]) {
          if (extra == Extra.monocle && side < 0) continue;
          final at = c + Offset(side * eyeX, eyeY);
          switch (extra) {
            case Extra.sunglasses:
              final shape = RRect.fromRectAndRadius(
                  Rect.fromCenter(center: at, width: lens * 2.1, height: lens * 1.6), Radius.circular(lens * 0.55));
              canvas.drawRRect(shape, Paint()..color = const Color(0xFF1E1A33));
              canvas.drawLine(at + Offset(-lens * 0.6, -lens * 0.4), at + Offset(-lens * 0.1, -lens * 0.55),
                  stroke
                    ..strokeWidth = r * 0.05
                    ..color = Colors.white.withValues(alpha: 0.7));
            case Extra.starShades:
              canvas.drawPath(_star(at, lens * 1.35), Paint()..color = const Color(0xCCFF8FC8));
              canvas.drawPath(_star(at, lens * 1.35), rim);
            case _:
              canvas.drawCircle(at, lens, Paint()..color = Colors.white.withValues(alpha: 0.25));
              canvas.drawCircle(at, lens, rim);
          }
        }
        if (extra == Extra.monocle) {
          final at = c + Offset(eyeX, eyeY);
          canvas.drawPath(
            Path()
              ..moveTo(at.dx + lens * 0.7, at.dy + lens * 0.7)
              ..quadraticBezierTo(at.dx + r * 0.5, at.dy + r * 0.8, at.dx + r * 0.2, at.dy + r * 1.0),
            stroke
              ..strokeWidth = r * 0.03
              ..color = const Color(0xFFE0A800),
          );
        } else {
          final l = c + Offset(-eyeX + lens, eyeY);
          final rr = c + Offset(eyeX - lens, eyeY);
          canvas.drawLine(l, rr, rim);
        }
      case Extra.mustache:
        final m = c + Offset(0, r * 0.27);
        final hair = Paint()..color = const Color(0xFF4A2E1E);
        for (final side in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(m.dx, m.dy - r * 0.04)
              ..quadraticBezierTo(m.dx + side * r * 0.2, m.dy - r * 0.14, m.dx + side * r * 0.42, m.dy - r * 0.02)
              ..quadraticBezierTo(m.dx + side * r * 0.5, m.dy - r * 0.12, m.dx + side * r * 0.46, m.dy - r * 0.18)
              ..quadraticBezierTo(m.dx + side * r * 0.56, m.dy + r * 0.04, m.dx + side * r * 0.3, m.dy + r * 0.07)
              ..quadraticBezierTo(m.dx + side * r * 0.12, m.dy + r * 0.08, m.dx, m.dy + r * 0.02)
              ..close(),
            hair,
          );
        }
    }
  }

  /// [hat] on a head of radius [r] at [c] (its top at c.dy - 0.86 r).
  static void drawHat(Canvas canvas, Offset c, double r, Hat hat) {
    final top = c.dy - r * 0.86;
    final x = c.dx;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.04
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0x33000000);
    void fill(Path p, Color color) {
      canvas.drawPath(p, Paint()..color = color);
      canvas.drawPath(p, outline);
    }

    switch (hat) {
      case Hat.none:
        return;
      case Hat.bow:
        final at = Offset(x + r * 0.48, top + r * 0.05);
        final bow = Path()
          ..moveTo(at.dx, at.dy)
          ..quadraticBezierTo(at.dx - r * 0.45, at.dy - r * 0.42, at.dx - r * 0.42, at.dy + r * 0.12)
          ..close()
          ..moveTo(at.dx, at.dy)
          ..quadraticBezierTo(at.dx + r * 0.45, at.dy - r * 0.42, at.dx + r * 0.42, at.dy + r * 0.12)
          ..close();
        fill(bow, const Color(0xFFFF5C8A));
        canvas.drawCircle(at, r * 0.1, Paint()..color = const Color(0xFFE8346E));
      case Hat.cap:
        final crown = Path()
          ..moveTo(x - r * 0.8, top + r * 0.22)
          ..quadraticBezierTo(x, top - r * 0.75, x + r * 0.8, top + r * 0.22)
          ..close();
        fill(crown, const Color(0xFF3FA9F5));
        final brim = Path()
          ..moveTo(x - r * 0.1, top + r * 0.18)
          ..quadraticBezierTo(x + r * 0.7, top + r * 0.02, x + r * 1.15, top + r * 0.3)
          ..quadraticBezierTo(x + r * 0.6, top + r * 0.36, x - r * 0.1, top + r * 0.3)
          ..close();
        fill(brim, const Color(0xFF1E78C8));
        canvas.drawCircle(Offset(x, top - r * 0.26), r * 0.07, Paint()..color = Colors.white);
      case Hat.beanie:
        final dome = Path()
          ..moveTo(x - r * 0.85, top + r * 0.25)
          ..quadraticBezierTo(x, top - r * 0.85, x + r * 0.85, top + r * 0.25)
          ..close();
        fill(dome, const Color(0xFF2EC9A0));
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, top + r * 0.2), width: r * 1.8, height: r * 0.3),
                Radius.circular(r * 0.15)),
            Paint()..color = const Color(0xFF1FA383));
        canvas.drawCircle(Offset(x, top - r * 0.5), r * 0.2, Paint()..color = Colors.white);
      case Hat.party:
        final cone = Path()
          ..moveTo(x - r * 0.45, top + r * 0.15)
          ..lineTo(x + r * 0.05, top - r * 1.05)
          ..lineTo(x + r * 0.5, top + r * 0.15)
          ..close();
        canvas.save();
        canvas.clipPath(cone);
        canvas.drawPath(cone, Paint()..color = const Color(0xFFFF5C8A));
        for (var i = 0; i < 5; i++) {
          canvas.drawLine(Offset(x - r, top - r * 0.9 + i * r * 0.3), Offset(x + r, top - r * 1.3 + i * r * 0.3),
              Paint()
                ..strokeWidth = r * 0.1
                ..color = const Color(0xFFFFD23F));
        }
        canvas.restore();
        canvas.drawPath(cone, outline);
        canvas.drawCircle(Offset(x + r * 0.05, top - r * 1.08), r * 0.13, Paint()..color = const Color(0xFF7B5CFF));
      case Hat.flowers:
        const petals = [Color(0xFFFF8FB8), Color(0xFFFFD23F), Color(0xFFB59CFF), Color(0xFF7FDCC4), Color(0xFFFF8FB8)];
        for (var i = 0; i < 5; i++) {
          final a = math.pi * (1.15 + i * 0.175);
          final at = c + Offset(math.cos(a), math.sin(a)) * r * 0.92;
          for (var k = 0; k < 5; k++) {
            final pa = k * math.pi * 2 / 5;
            canvas.drawCircle(at + Offset(math.cos(pa), math.sin(pa)) * r * 0.1, r * 0.09, Paint()..color = petals[i]);
          }
          canvas.drawCircle(at, r * 0.07, Paint()..color = const Color(0xFFFFF3B8));
        }
      case Hat.chef:
        final puff = Paint()..color = Colors.white;
        for (final (dx, dy, k) in const [(-0.35, -0.55, 0.32), (0.0, -0.72, 0.36), (0.35, -0.55, 0.32)]) {
          canvas.drawCircle(Offset(x + dx * r, top + dy * r), k * r, puff);
          canvas.drawCircle(Offset(x + dx * r, top + dy * r), k * r, outline);
        }
        final band = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, top - r * 0.05), width: r * 1.2, height: r * 0.42), Radius.circular(r * 0.08));
        canvas.drawRRect(band, puff);
        canvas.drawRRect(band, outline);
      case Hat.headphones:
        final band = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.14
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF7B5CFF);
        canvas.drawArc(Rect.fromCircle(center: c, radius: r * 1.02), math.pi * 1.08, math.pi * 0.84, false, band);
        for (final side in [-1.0, 1.0]) {
          final cup = RRect.fromRectAndRadius(
              Rect.fromCenter(center: c + Offset(side * r * 0.98, -r * 0.05), width: r * 0.36, height: r * 0.58),
              Radius.circular(r * 0.16));
          canvas.drawRRect(cup, Paint()..color = const Color(0xFFFF5C8A));
          canvas.drawRRect(cup, outline);
        }
      case Hat.cowboy:
        final brim = Path()
          ..moveTo(x - r * 1.2, top + r * 0.1)
          ..quadraticBezierTo(x, top + r * 0.45, x + r * 1.2, top + r * 0.1)
          ..quadraticBezierTo(x, top + r * 0.2, x - r * 1.2, top + r * 0.1)
          ..close();
        final crown = Path()
          ..moveTo(x - r * 0.55, top + r * 0.2)
          ..quadraticBezierTo(x - r * 0.6, top - r * 0.65, x - r * 0.25, top - r * 0.55)
          ..quadraticBezierTo(x, top - r * 0.4, x + r * 0.25, top - r * 0.55)
          ..quadraticBezierTo(x + r * 0.6, top - r * 0.65, x + r * 0.55, top + r * 0.2)
          ..close();
        fill(crown, const Color(0xFFB9783F));
        canvas.drawRect(Rect.fromLTWH(x - r * 0.55, top - r * 0.05, r * 1.1, r * 0.14), Paint()..color = const Color(0xFF6B3E1E));
        fill(brim, const Color(0xFFA8672F));
      case Hat.pirate:
        final hatPath = Path()
          ..moveTo(x - r * 1.05, top + r * 0.2)
          ..quadraticBezierTo(x - r * 0.8, top - r * 0.75, x, top - r * 0.55)
          ..quadraticBezierTo(x + r * 0.8, top - r * 0.75, x + r * 1.05, top + r * 0.2)
          ..quadraticBezierTo(x, top - r * 0.05, x - r * 1.05, top + r * 0.2)
          ..close();
        fill(hatPath, const Color(0xFF2B2340));
        final skull = Offset(x, top - r * 0.25);
        canvas.drawCircle(skull, r * 0.13, Paint()..color = Colors.white);
        for (final s in [-1.0, 1.0]) {
          canvas.drawLine(skull + Offset(-r * 0.18 * s, r * 0.1), skull + Offset(r * 0.18 * s, r * 0.24),
              Paint()
                ..strokeWidth = r * 0.05
                ..strokeCap = StrokeCap.round
                ..color = Colors.white);
        }
      case Hat.topHat:
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, top + r * 0.12), width: r * 1.5, height: r * 0.16),
                Radius.circular(r * 0.08)),
            Paint()..color = const Color(0xFF26203A));
        final tube = RRect.fromRectAndRadius(Rect.fromLTRB(x - r * 0.48, top - r * 0.95, x + r * 0.48, top + r * 0.1),
            Radius.circular(r * 0.08));
        canvas.drawRRect(tube, Paint()..color = const Color(0xFF2B2340));
        canvas.drawRect(Rect.fromLTRB(x - r * 0.48, top - r * 0.2, x + r * 0.48, top - r * 0.04), Paint()..color = const Color(0xFFE8344E));
      case Hat.wizard:
        final cone = Path()
          ..moveTo(x - r * 0.7, top + r * 0.15)
          ..quadraticBezierTo(x - r * 0.1, top - r * 0.6, x + r * 0.35, top - r * 1.35)
          ..quadraticBezierTo(x + r * 0.25, top - r * 0.6, x + r * 0.7, top + r * 0.15)
          ..close();
        fill(cone, const Color(0xFF5B3FD9));
        canvas.drawOval(Rect.fromCenter(center: Offset(x, top + r * 0.13), width: r * 1.7, height: r * 0.26),
            Paint()..color = const Color(0xFF4A2FC0));
        final star = Paint()..color = const Color(0xFFFFD23F);
        canvas.drawPath(_star(Offset(x - r * 0.05, top - r * 0.35), r * 0.13), star);
        canvas.drawPath(_star(Offset(x + r * 0.2, top - r * 0.8), r * 0.08), star);
      case Hat.viking:
        final dome = Path()
          ..moveTo(x - r * 0.85, top + r * 0.25)
          ..quadraticBezierTo(x, top - r * 0.8, x + r * 0.85, top + r * 0.25)
          ..close();
        for (final side in [-1.0, 1.0]) {
          final horn = Path()
            ..moveTo(x + side * r * 0.6, top - r * 0.05)
            ..quadraticBezierTo(x + side * r * 1.25, top - r * 0.1, x + side * r * 1.2, top - r * 0.85)
            ..quadraticBezierTo(x + side * r * 1.0, top - r * 0.35, x + side * r * 0.5, top - r * 0.3)
            ..close();
          fill(horn, const Color(0xFFFFF1D6));
        }
        fill(dome, const Color(0xFFB9C4D6));
        canvas.drawRect(Rect.fromLTRB(x - r * 0.85, top + r * 0.06, x + r * 0.85, top + r * 0.25), Paint()..color = const Color(0xFFE0A800));
      case Hat.halo:
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, top - r * 0.45), width: r * 1.2, height: r * 0.34),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.12
            ..color = const Color(0xFFFFD23F)
            ..maskFilter = MaskFilter.blur(BlurStyle.solid, r * 0.06),
        );
      case Hat.crown:
        final s = r * 1.15;
        final left = x - s / 2;
        final y0 = top - s * 0.5;
        final crown = Path()
          ..moveTo(left, y0 + s * 0.6)
          ..lineTo(left, y0 + s * 0.12)
          ..lineTo(left + s * 0.25, y0 + s * 0.36)
          ..lineTo(left + s * 0.5, y0)
          ..lineTo(left + s * 0.75, y0 + s * 0.36)
          ..lineTo(left + s, y0 + s * 0.12)
          ..lineTo(left + s, y0 + s * 0.6)
          ..close();
        canvas.drawPath(
            crown,
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE27A), Color(0xFFF2A900)],
              ).createShader(crown.getBounds()));
        canvas.drawPath(crown, outline);
        for (final (dx, col) in const [(0.25, Color(0xFF3FA9F5)), (0.5, Color(0xFFE8344E)), (0.75, Color(0xFF2EC9A0))]) {
          canvas.drawCircle(Offset(left + s * dx, y0 + s * 0.45), s * 0.07, Paint()..color = col);
        }
    }
  }

  /// [backdrop] filling [rect]; [soft] is the plain one's colour.
  static void drawBackdrop(Canvas canvas, Rect rect, Backdrop backdrop, Color soft) {
    final c = rect.center;
    final s = rect.width;
    switch (backdrop) {
      case Backdrop.soft:
        canvas.drawRect(rect, Paint()..color = soft);
      case Backdrop.mint:
        canvas.drawRect(rect, Paint()..color = const Color(0xFFCFF5E4));
      case Backdrop.peach:
        canvas.drawRect(rect, Paint()..color = const Color(0xFFFFDCC8));
      case Backdrop.sky:
        canvas.drawRect(rect, Paint()..color = const Color(0xFFCDE8FF));
      case Backdrop.lilac:
        canvas.drawRect(rect, Paint()..color = const Color(0xFFE6DAFF));
      case Backdrop.sunburst:
        canvas.drawRect(rect, Paint()..color = const Color(0xFFFFD45C));
        final ray = Paint()..color = const Color(0xFFFFB020);
        for (var i = 0; i < 12; i++) {
          final a = i * math.pi / 6;
          canvas.drawPath(
            Path()
              ..moveTo(c.dx, c.dy)
              ..lineTo(c.dx + math.cos(a - 0.13) * s, c.dy + math.sin(a - 0.13) * s)
              ..lineTo(c.dx + math.cos(a + 0.13) * s, c.dy + math.sin(a + 0.13) * s)
              ..close(),
            ray,
          );
        }
      case Backdrop.hearts:
        canvas.drawRect(rect, Paint()..color = const Color(0xFFFFD1E3));
        final heart = Paint()..color = const Color(0xFFFF8FB8);
        for (final (dx, dy, k) in const [(0.18, 0.2, 0.07), (0.8, 0.18, 0.06), (0.12, 0.62, 0.05), (0.88, 0.6, 0.07), (0.5, 0.1, 0.05), (0.3, 0.88, 0.06), (0.72, 0.9, 0.05)]) {
          canvas.drawPath(_heart(rect.topLeft + Offset(dx * s, dy * s), k * s), heart);
        }
      case Backdrop.confetti:
        canvas.drawRect(rect, Paint()..color = const Color(0xFFFFF4D6));
        const colors = [Color(0xFFFF5C8A), Color(0xFF3FA9F5), Color(0xFF2EC9A0), Color(0xFFFFB020), Color(0xFF9B59F6)];
        final rnd = math.Random(3);
        for (var i = 0; i < 26; i++) {
          canvas.save();
          canvas.translate(rect.left + rnd.nextDouble() * s, rect.top + rnd.nextDouble() * s);
          canvas.rotate(rnd.nextDouble() * math.pi);
          canvas.drawRRect(
              RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s * 0.06, height: s * 0.03),
                  Radius.circular(s * 0.01)),
              Paint()..color = colors[i % colors.length]);
          canvas.restore();
        }
      case Backdrop.night:
        canvas.drawRect(
            rect,
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1E2A6E), Color(0xFF4A3FA0)],
              ).createShader(rect));
        final star = Paint()..color = const Color(0xFFFFF3B8);
        for (final (dx, dy, k) in const [(0.15, 0.2, 0.03), (0.82, 0.15, 0.035), (0.1, 0.6, 0.02), (0.9, 0.55, 0.025), (0.5, 0.08, 0.02), (0.3, 0.9, 0.02), (0.75, 0.88, 0.025)]) {
          _sparkle(canvas, rect.topLeft + Offset(dx * s, dy * s), k * s * 1.5, star);
        }
        canvas.drawCircle(rect.topLeft + Offset(s * 0.78, s * 0.3), s * 0.08, Paint()..color = const Color(0xFFFFF3B8));
        canvas.drawCircle(rect.topLeft + Offset(s * 0.82, s * 0.27), s * 0.07, Paint()..color = const Color(0xFF2B3480));
      case Backdrop.rainbow:
        canvas.drawRect(rect, Paint()..color = const Color(0xFFDDF1FF));
        const bands = [Color(0xFFFF6B7A), Color(0xFFFFB347), Color(0xFFFFE066), Color(0xFF7ED957), Color(0xFF5AB8FF), Color(0xFFB08CFF)];
        for (final (i, col) in bands.indexed) {
          canvas.drawCircle(Offset(c.dx, rect.bottom), s * (0.62 - i * 0.07), Paint()..color = col);
        }
        canvas.drawCircle(Offset(c.dx, rect.bottom), s * 0.2, Paint()..color = const Color(0xFFDDF1FF));
      case Backdrop.galaxy:
        canvas.drawRect(
            rect,
            Paint()
              ..shader = const RadialGradient(
                center: Alignment(0.3, -0.3),
                colors: [Color(0xFFB04CFF), Color(0xFF4A2FC0), Color(0xFF160E3A)],
              ).createShader(rect));
        final star = Paint()..color = Colors.white;
        final rnd = math.Random(9);
        for (var i = 0; i < 18; i++) {
          canvas.drawCircle(rect.topLeft + Offset(rnd.nextDouble() * s, rnd.nextDouble() * s), s * (0.006 + rnd.nextDouble() * 0.01), star);
        }
    }
  }
}
