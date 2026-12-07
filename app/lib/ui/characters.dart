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
const _blush = Color(0x66FF6F91);
const _pink = Color(0xFFFFA3C2);

/// Draws characters, in layers so the board's character pieces can put
/// their shaded ball between them: [behind] (ears, horns, mane), the head,
/// then [front] (markings, eyes, mouth, nose, hat, extras).
abstract final class CharacterArt {
  /// The fur colour [look] uses.
  static Color furColor(Look look) => look.fur.color ?? look.character.color;

  /// A paint for the fur, with the special finishes as gradients.
  static Paint furPaint(Look look, Offset c, double r, {Color? body}) {
    final base = body ?? furColor(look);
    final rect = Rect.fromCircle(center: c, radius: r * 1.4);
    final paint = Paint()..color = base;
    if (body != null) return paint;
    switch (look.fur) {
      case Fur.gold:
        paint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF0A8), Color(0xFFFFC93C), Color(0xFFE09A00)],
        ).createShader(rect);
      case Fur.ice:
        paint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFBDE8FF), Color(0xFF7FC8F5)],
        ).createShader(rect);
      case Fur.lava:
        paint.shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFC93C), Color(0xFFFF6A1A), Color(0xFFD6243F)],
        ).createShader(rect);
      case Fur.galaxy:
        paint.shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFF9B7BFF), Color(0xFF5B3FD9), Color(0xFF2A1A6E)],
        ).createShader(rect);
      case Fur.rainbow:
        paint.shader = const SweepGradient(
          colors: [
            Color(0xFFFF8FB8),
            Color(0xFFFFC94D),
            Color(0xFF8BE38A),
            Color(0xFF7FC8FF),
            Color(0xFFB59CFF),
            Color(0xFFFF8FB8),
          ],
        ).createShader(rect);
      case _:
        break;
    }
    return paint;
  }

  static Color _dark(Color c) => Color.lerp(c, Colors.black, 0.28)!;

  /// Ears, horns, spikes and the unicorn's mane, behind the head.
  /// [compact] keeps tall ears and antennae within about 1.6 head radii
  /// of the middle (the board's character pieces).
  static void behind(Canvas canvas, Offset c, double r, Look look, {Color? body, bool compact = false}) {
    final ch = look.character;
    final fill = furPaint(look, c, r, body: body);
    final dark = Paint()..color = _dark(body ?? furColor(look));
    switch (ch) {
      case Character.cat:
        _pointyEars(canvas, c, r, fill, Paint()..color = _pink);
      case Character.fox:
        _pointyEars(canvas, c, r, fill, Paint()..color = const Color(0xFF3A2A2A), tall: 1.15);
      case Character.bunny:
        final k = compact ? 0.62 : 1.0;
        for (final side in [-1.0, 1.0]) {
          final base = c + Offset(side * r * 0.45, -r * (compact ? 0.62 : 0.7));
          canvas.save();
          canvas.translate(base.dx, base.dy);
          canvas.rotate(side * 0.18);
          canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.75 * k), width: r * 0.55, height: r * 1.55 * k), fill);
          canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.72 * k), width: r * 0.28, height: r * 1.15 * k),
              Paint()..color = _pink);
          canvas.restore();
        }
      case Character.bear || Character.panda || Character.koala:
        final big = ch == Character.koala ? 1.5 : 1.0;
        final ear = ch == Character.panda ? (Paint()..color = _ink) : fill;
        final inner = Paint()..color = ch == Character.koala ? const Color(0xFFF3D5E0) : const Color(0x33000000);
        for (final side in [-1.0, 1.0]) {
          final at = c + Offset(side * r * (ch == Character.koala ? 0.92 : 0.72), -r * 0.72);
          canvas.drawCircle(at, r * 0.36 * big, ear);
          if (ch != Character.panda) canvas.drawCircle(at, r * 0.2 * big, inner);
        }
      case Character.frog:
        for (final side in [-1.0, 1.0]) {
          canvas.drawCircle(c + Offset(side * r * 0.48, -r * 0.78), r * 0.38, fill);
        }
      case Character.chick:
        final tuft = Paint()..color = const Color(0xFFFFB13D);
        for (final (dx, h) in [(-0.18, 0.42), (0.0, 0.55), (0.18, 0.42)]) {
          canvas.drawOval(
              Rect.fromCenter(center: c + Offset(dx * r, -r * (0.95 + h * 0.3)), width: r * 0.16, height: r * h), tuft);
        }
      case Character.pig:
        for (final side in [-1.0, 1.0]) {
          final tip = c + Offset(side * r * 0.85, -r * 1.05);
          canvas.drawPath(
            Path()
              ..moveTo(c.dx + side * r * 0.35, c.dy - r * 0.85)
              ..quadraticBezierTo(tip.dx, tip.dy, c.dx + side * r * 0.9, c.dy - r * 0.35)
              ..close(),
            dark,
          );
        }
      case Character.owl:
        for (final side in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(c.dx + side * r * 0.35, c.dy - r * 0.85)
              ..lineTo(c.dx + side * r * 0.95, c.dy - r * 1.25)
              ..lineTo(c.dx + side * r * 0.85, c.dy - r * 0.45)
              ..close(),
            dark,
          );
        }
      case Character.alien:
        final stalk = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.09
          ..color = dark.color;
        for (final side in [-1.0, 1.0]) {
          final tip = c + Offset(side * r * 0.62, -r * (compact ? 1.22 : 1.42));
          canvas.drawLine(c + Offset(side * r * 0.3, -r * 0.8), tip, stalk);
          canvas.drawCircle(tip, r * 0.15, Paint()..color = const Color(0xFFFF6FD8));
        }
      case Character.robot:
        final metal = Paint()..color = const Color(0xFF7D8AA0);
        final tip = compact ? 1.18 : 1.36;
        canvas.drawLine(
            c + Offset(0, -r * 0.9),
            c + Offset(0, -r * (tip - 0.06)),
            Paint()
              ..strokeWidth = r * 0.09
              ..color = metal.color);
        canvas.drawCircle(c + Offset(0, -r * tip), r * 0.15, Paint()..color = const Color(0xFFFF4D6A));
        for (final side in [-1.0, 1.0]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: c + Offset(side * r * 1.02, 0), width: r * 0.22, height: r * 0.55),
                Radius.circular(r * 0.08)),
            metal,
          );
        }
      case Character.dino:
        final spike = Paint()..color = const Color(0xFFFFB84D);
        for (final (dx, h) in [(-0.45, 0.32), (-0.15, 0.42), (0.15, 0.42), (0.45, 0.32)]) {
          canvas.drawPath(
            Path()
              ..moveTo(c.dx + (dx - 0.14) * r, c.dy - r * 0.86)
              ..lineTo(c.dx + dx * r, c.dy - r * (0.86 + h))
              ..lineTo(c.dx + (dx + 0.14) * r, c.dy - r * 0.86)
              ..close(),
            spike,
          );
        }
      case Character.dragon:
        final horn = Paint()..color = const Color(0xFFFFD27A);
        for (final side in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(c.dx + side * r * 0.3, c.dy - r * 0.8)
              ..quadraticBezierTo(c.dx + side * r * 0.5, c.dy - r * 1.4, c.dx + side * r * 0.85, c.dy - r * 1.45)
              ..quadraticBezierTo(c.dx + side * r * 0.65, c.dy - r * 1.05, c.dx + side * r * 0.68, c.dy - r * 0.62)
              ..close(),
            horn,
          );
          canvas.drawPath(
            Path()
              ..moveTo(c.dx + side * r * 0.85, c.dy - r * 0.3)
              ..lineTo(c.dx + side * r * 1.35, c.dy - r * 0.75)
              ..lineTo(c.dx + side * r * 1.0, c.dy + r * 0.1)
              ..close(),
            dark,
          );
        }
      case Character.unicorn:
        const mane = [Color(0xFFFF8FB8), Color(0xFFFFC94D), Color(0xFF7FDCC4), Color(0xFF9B8CFF)];
        for (final (i, col) in mane.indexed) {
          canvas.drawCircle(c + Offset(r * (0.55 + i * 0.12), -r * (0.6 - i * 0.38)), r * 0.36, Paint()..color = col);
        }
        for (final side in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(c.dx + side * r * 0.38, c.dy - r * 0.82)
              ..lineTo(c.dx + side * r * 0.62, c.dy - r * 1.25)
              ..lineTo(c.dx + side * r * 0.8, c.dy - r * 0.6)
              ..close(),
            Paint()..color = const Color(0xFFFFD6E8),
          );
        }
      case Character.dog || Character.penguin || Character.ghost:
        break;
    }
  }

  /// The head itself (round, or the robot's box and the ghost's sheet).
  static void head(Canvas canvas, Offset c, double r, Look look) {
    final ch = look.character;
    final fill = furPaint(look, c, r);
    final base = furColor(look);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.06
      ..color = Color.lerp(base, Colors.black, 0.35)!.withValues(alpha: base.computeLuminance() > 0.85 ? 0.35 : 0.0);
    switch (ch) {
      case Character.robot:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCircle(center: c, radius: r * 0.95), Radius.circular(r * 0.35)), fill);
      case Character.ghost:
        final path = Path()
          ..moveTo(c.dx - r, c.dy + r * 0.9)
          ..lineTo(c.dx - r, c.dy)
          ..arcToPoint(Offset(c.dx + r, c.dy), radius: Radius.circular(r))
          ..lineTo(c.dx + r, c.dy + r * 0.9);
        for (var i = 0; i < 4; i++) {
          final x0 = c.dx + r - i * r / 2;
          path.quadraticBezierTo(x0 - r / 8, c.dy + r * 1.2, x0 - r / 4, c.dy + r * 0.9);
          path.quadraticBezierTo(x0 - r * 3 / 8, c.dy + r * 0.65, x0 - r / 2, c.dy + r * 0.9);
        }
        path.close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, outline);
      case _:
        canvas.drawCircle(c, r, fill);
        canvas.drawCircle(c, r, outline);
    }
    // Special furs get a little sparkle.
    if (look.fur == Fur.galaxy || look.fur == Fur.ice || look.fur == Fur.gold) {
      final dot = Paint()..color = Colors.white.withValues(alpha: look.fur == Fur.galaxy ? 0.9 : 0.7);
      for (final (dx, dy, k) in const [(-0.55, -0.45, 0.06), (0.5, -0.6, 0.045), (0.62, 0.35, 0.05), (-0.7, 0.3, 0.04)]) {
        _sparkle(canvas, c + Offset(dx * r, dy * r), r * k * 1.6, dot);
      }
    }
  }

  /// Markings, eyes, cheeks, mouth, noses, the hat and the extra.
  static void front(Canvas canvas, Offset c, double r, Look look,
      {Expression expression = Expression.happy, Color? body, bool hat = true, bool compact = false}) {
    final ch = look.character;
    final base = body ?? furColor(look);
    final dark = Paint()..color = _dark(base);
    switch (ch) {
      case Character.panda:
        for (final side in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(c.dx + side * r * 0.38, c.dy - r * 0.02);
          canvas.rotate(side * -0.5);
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 0.42, height: r * 0.55), Paint()..color = _ink);
          canvas.restore();
        }
      case Character.fox:
        final muzzle = Path()
          ..moveTo(c.dx - r * 0.98, c.dy + r * 0.1)
          ..quadraticBezierTo(c.dx - r * 0.3, c.dy + r * 0.05, c.dx, c.dy + r * 0.25)
          ..quadraticBezierTo(c.dx + r * 0.3, c.dy + r * 0.05, c.dx + r * 0.98, c.dy + r * 0.1)
          ..arcToPoint(Offset(c.dx - r * 0.98, c.dy + r * 0.1), radius: Radius.circular(r), clockwise: true);
        canvas.drawPath(muzzle, Paint()..color = Colors.white.withValues(alpha: 0.92));
      case Character.penguin:
        canvas.drawPath(
          Path()
            ..addOval(Rect.fromCenter(center: c + Offset(-r * 0.3, r * 0.12), width: r * 0.95, height: r * 1.25))
            ..addOval(Rect.fromCenter(center: c + Offset(r * 0.3, r * 0.12), width: r * 0.95, height: r * 1.25)),
          Paint()..color = Colors.white.withValues(alpha: 0.95),
        );
      case Character.owl:
        for (final side in [-1.0, 1.0]) {
          canvas.drawCircle(c + Offset(side * r * 0.4, -r * 0.05), r * 0.38, Paint()..color = const Color(0xFFFFF4E0));
        }
      case Character.dog:
        canvas.drawOval(Rect.fromCenter(center: c + Offset(r * 0.42, -r * 0.18), width: r * 0.55, height: r * 0.5),
            Paint()..color = Color.lerp(base, Colors.white, 0.6)!);
      case Character.robot:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: c + Offset(0, -r * 0.05), width: r * 1.45, height: r * 0.72), Radius.circular(r * 0.2)),
          Paint()..color = const Color(0xFF26324A),
        );
      case _:
        break;
    }

    final eyeY = ch == Character.frog ? -r * 0.78 : -r * 0.05;
    final eyeX = ch == Character.frog ? r * 0.48 : (ch == Character.alien ? r * 0.36 : r * 0.38);
    _eyes(canvas, c, r, look, expression, eyeX, eyeY);
    if (ch != Character.robot) {
      for (final side in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(center: c + Offset(side * r * 0.62, r * 0.22), width: r * 0.3, height: r * 0.18),
          Paint()..color = ch == Character.ghost ? const Color(0x669B8CFF) : _blush,
        );
      }
    }
    _mouth(canvas, c, r, ch, expression);

    // In front: floppy dog ears, the unicorn's horn, noses.
    switch (ch) {
      case Character.dog:
        for (final side in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(c.dx + side * r * 0.88, c.dy - r * 0.35);
          canvas.rotate(side * 0.35);
          canvas.drawOval(Rect.fromCenter(center: Offset(0, r * 0.3), width: r * 0.48, height: r * 0.95), dark);
          canvas.restore();
        }
        canvas.drawOval(Rect.fromCenter(center: c + Offset(0, r * 0.2), width: r * 0.26, height: r * 0.18), Paint()..color = _ink);
      case Character.bear || Character.koala:
        final k = ch == Character.koala;
        canvas.drawOval(
          Rect.fromCenter(center: c + Offset(0, r * 0.2), width: r * (k ? 0.42 : 0.26), height: r * (k ? 0.36 : 0.18)),
          Paint()..color = _ink,
        );
      case Character.pig:
        final snout = Rect.fromCenter(center: c + Offset(0, r * 0.25), width: r * 0.62, height: r * 0.42);
        canvas.drawOval(snout, dark);
        for (final side in [-1.0, 1.0]) {
          canvas.drawOval(Rect.fromCenter(center: snout.center + Offset(side * r * 0.12, 0), width: r * 0.1, height: r * 0.16),
              Paint()..color = const Color(0xFF8A3A55));
        }
      case Character.chick || Character.penguin || Character.owl:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r * 0.16, c.dy + r * 0.14)
            ..lineTo(c.dx + r * 0.16, c.dy + r * 0.14)
            ..lineTo(c.dx, c.dy + r * 0.38)
            ..close(),
          Paint()..color = const Color(0xFFFF9A1A),
        );
      case Character.cat || Character.fox:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r * 0.09, c.dy + r * 0.17)
            ..lineTo(c.dx + r * 0.09, c.dy + r * 0.17)
            ..lineTo(c.dx, c.dy + r * 0.27)
            ..close(),
          Paint()..color = ch == Character.fox ? _ink : const Color(0xFFFF6F91),
        );
        final w = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.04
          ..color = _ink.withValues(alpha: 0.5);
        for (final side in [-1.0, 1.0]) {
          for (final dy in [0.18, 0.32]) {
            canvas.drawLine(c + Offset(side * r * 0.62, r * dy), c + Offset(side * r * 0.98, r * (dy - 0.06)), w);
          }
        }
      case Character.dino || Character.dragon:
        for (final side in [-1.0, 1.0]) {
          canvas.drawCircle(c + Offset(side * r * 0.12, r * 0.22), r * 0.05, Paint()..color = dark.color);
        }
      case Character.unicorn:
        final horn = Path()
          ..moveTo(c.dx - r * 0.16, c.dy - r * 0.86)
          ..lineTo(c.dx, c.dy - r * (compact ? 1.45 : 1.62))
          ..lineTo(c.dx + r * 0.16, c.dy - r * 0.86)
          ..close();
        canvas.drawPath(horn, Paint()..color = const Color(0xFFFFCB45));
        final stripe = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.05
          ..color = const Color(0xFFFFF1B8);
        for (final t in [0.3, 0.55, 0.78]) {
          final y = c.dy - r * (0.86 + 0.76 * t);
          final half = r * 0.16 * (1 - t);
          canvas.drawLine(Offset(c.dx - half, y + r * 0.05), Offset(c.dx + half, y - r * 0.05), stripe);
        }
      case _:
        break;
    }
    drawExtra(canvas, c, r, look.extra, eyeX, eyeY);
    if (hat) drawHat(canvas, c, r, look.hat);
  }

  static void _pointyEars(Canvas canvas, Offset c, double r, Paint fill, Paint inner, {double tall = 1}) {
    for (final side in [-1.0, 1.0]) {
      final ear = Path()
        ..moveTo(c.dx + side * r * 0.2, c.dy - r * 0.85)
        ..lineTo(c.dx + side * r * 0.78, c.dy - r * 1.25 * tall)
        ..lineTo(c.dx + side * r * 0.92, c.dy - r * 0.35)
        ..close();
      canvas.drawPath(ear, fill);
      final innerEar = Path()
        ..moveTo(c.dx + side * r * 0.4, c.dy - r * 0.78)
        ..lineTo(c.dx + side * r * 0.76, c.dy - r * 1.08 * tall)
        ..lineTo(c.dx + side * r * 0.82, c.dy - r * 0.5)
        ..close();
      canvas.drawPath(innerEar, inner);
    }
  }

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

  static void _eyes(Canvas canvas, Offset c, double r, Look look, Expression expression, double dx, double dy) {
    final ch = look.character;
    final ink = Paint()..color = _ink;
    final big = ch == Character.alien || ch == Character.owl;
    final style = expression == Expression.happy ? look.eyes : null;
    final onDark = ch == Character.panda || ch == Character.robot;
    for (final side in [-1.0, 1.0]) {
      final at = c + Offset(side * dx, dy);
      switch (style) {
        case Eyes.hearts:
          canvas.drawPath(_heart(at, r * 0.15), Paint()..color = const Color(0xFFFF4D7E));
          canvas.drawCircle(at + Offset(-r * 0.05, -r * 0.05), r * 0.035, Paint()..color = Colors.white);
          continue;
        case Eyes.stars:
          canvas.drawPath(_star(at, r * 0.18), Paint()..color = const Color(0xFFFFC21A));
          canvas.drawPath(
              _star(at, r * 0.18),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = r * 0.03
                ..color = const Color(0xFFB87800));
          continue;
        case Eyes.swirl:
          final pen = Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = r * 0.05
            ..color = onDark ? const Color(0xFF5CF2FF) : _ink;
          final spiral = Path()..moveTo(at.dx, at.dy);
          for (var t = 0.0; t < math.pi * 4; t += 0.3) {
            final d = r * 0.012 * t;
            spiral.lineTo(at.dx + math.cos(t * side) * d, at.dy + math.sin(t * side) * d);
          }
          canvas.drawPath(spiral, pen);
          continue;
        case _:
          break;
      }
      if (ch == Character.robot) {
        final glow = Paint()..color = expression == Expression.sad ? const Color(0xFF6FA8FF) : const Color(0xFF5CF2FF);
        if (style == Eyes.sleepy || (style == Eyes.wink && side > 0)) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: r * 0.3, height: r * 0.07), Radius.circular(r * 0.03)),
              glow);
        } else {
          canvas.drawRRect(
              RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: r * 0.3, height: r * 0.24), Radius.circular(r * 0.06)),
              glow);
        }
        continue;
      }
      final arcPen = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.11
        ..color = ch == Character.panda ? Colors.white : _ink;
      if (style == Eyes.sleepy || (style == Eyes.wink && side > 0) || (style == Eyes.classic && !big)) {
        if (style == Eyes.sleepy) {
          // Closed and peaceful: little downward curves.
          canvas.drawArc(Rect.fromCenter(center: at + Offset(0, -r * 0.04), width: r * 0.3, height: r * 0.22), math.pi * 0.1,
              math.pi * 0.8, false, arcPen);
        } else {
          canvas.drawArc(Rect.fromCenter(center: at + Offset(0, r * 0.05), width: r * 0.3, height: r * 0.3), math.pi * 1.1,
              math.pi * 0.8, false, arcPen);
        }
        continue;
      }
      final sparkly = style == Eyes.sparkle;
      final w = big || sparkly ? r * 0.32 : r * 0.2;
      final h = big || sparkly ? r * 0.38 : (expression == Expression.wow ? r * 0.28 : r * 0.24);
      if (ch == Character.panda) {
        canvas.drawOval(Rect.fromCenter(center: at, width: w * 1.5, height: h * 1.4), Paint()..color = Colors.white);
      }
      canvas.drawOval(Rect.fromCenter(center: at, width: w, height: h), ink);
      if (sparkly) {
        canvas.drawOval(Rect.fromCenter(center: at + Offset(0, h * 0.15), width: w * 0.7, height: h * 0.5),
            Paint()..color = const Color(0xFF7B5CFF));
        canvas.drawCircle(at + Offset(-w * 0.2, -h * 0.22), w * 0.24, Paint()..color = Colors.white);
        canvas.drawCircle(at + Offset(w * 0.2, h * 0.2), w * 0.1, Paint()..color = Colors.white);
      } else {
        canvas.drawCircle(at + Offset(-w * 0.18, -h * 0.2), w * 0.2, Paint()..color = Colors.white);
      }
      if (expression == Expression.sad) {
        final brow = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.07
          ..color = ch == Character.panda ? Colors.white : _ink;
        canvas.drawLine(at + Offset(-side * w * 0.6, -h * 1.05), at + Offset(side * w * 0.5, -h * 0.8), brow);
      }
    }
  }

  static void _mouth(Canvas canvas, Offset c, double r, Character ch, Expression expression) {
    if (ch == Character.chick || ch == Character.penguin || ch == Character.owl || ch == Character.pig) return;
    final y = ch == Character.dog || ch == Character.bear || ch == Character.koala ? r * 0.36 : r * 0.3;
    final at = c + Offset(0, y);
    final robot = ch == Character.robot;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.08
      ..color = robot ? const Color(0xFF5CF2FF) : _ink;
    switch (expression) {
      case Expression.happy:
        final mouth = Path()
          ..moveTo(at.dx - r * 0.2, at.dy - r * 0.03)
          ..quadraticBezierTo(at.dx, at.dy + r * 0.34, at.dx + r * 0.2, at.dy - r * 0.03)
          ..close();
        if (robot) {
          canvas.drawPath(mouth, pen);
        } else {
          canvas.drawPath(mouth, Paint()..color = const Color(0xFF7A2E3E));
          canvas.save();
          canvas.clipPath(mouth);
          canvas.drawCircle(at + Offset(0, r * 0.2), r * 0.12, Paint()..color = const Color(0xFFFF7B95));
          canvas.restore();
        }
      case Expression.sad:
        canvas.drawArc(Rect.fromCenter(center: at + Offset(0, r * 0.14), width: r * 0.34, height: r * 0.22), math.pi * 1.15,
            math.pi * 0.7, false, pen);
      case Expression.wow:
        canvas.drawOval(Rect.fromCenter(center: at + Offset(0, r * 0.05), width: r * 0.2, height: r * 0.26),
            Paint()..color = robot ? const Color(0xFF5CF2FF) : const Color(0xFF7A2E3E));
    }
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

  /// The round backdrop behind the face, filling the circle in [rect].
  static void backdrop(Canvas canvas, Rect rect, Look look) => drawBackdrop(canvas, rect, look.backdrop, look.character.background);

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

  /// The whole character, filling [size] (a square), in its round backdrop.
  static void paintFull(Canvas canvas, Size size, Look look, {Expression expression = Expression.happy, bool backdrop = true}) {
    final s = size.width;
    final full = Offset(s / 2, s / 2);
    if (backdrop) {
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: full, radius: s / 2)));
      CharacterArt.backdrop(canvas, Offset.zero & size, look);
    }
    // Room on top for tall hats.
    final tall = look.hat == Hat.wizard || look.hat == Hat.party || look.hat == Hat.topHat || look.hat == Hat.crown;
    final r = s * (tall ? 0.27 : 0.3);
    final c = Offset(s / 2, s * (tall ? 0.6 : 0.56));
    behind(canvas, c, r, look);
    head(canvas, c, r, look);
    front(canvas, c, r, look, expression: expression);
    if (backdrop) canvas.restore();
  }
}

/// Paints [look] filling [size] (a square), looking [expression].
class CharacterPainter extends CustomPainter {
  CharacterPainter(this.look, {this.expression = Expression.happy, this.background = true});
  final Look look;
  final Expression expression;

  /// The round backdrop behind the face.
  final bool background;

  @override
  void paint(Canvas canvas, Size size) =>
      CharacterArt.paintFull(canvas, size, look, expression: expression, backdrop: background);

  @override
  bool shouldRepaint(CharacterPainter old) =>
      old.look != look || old.expression != expression || old.background != background;
}

/// A character in a circle, [size] wide.
class CharacterFace extends StatelessWidget {
  const CharacterFace({super.key, required this.look, required this.size, this.expression = Expression.happy});
  final Look look;
  final double size;
  final Expression expression;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: CharacterPainter(look, expression: expression));
}
