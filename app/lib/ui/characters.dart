import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The player's character on the leaderboards: a round, smiling face drawn
/// right here (no images). The first six are free; the rest cost coins.
enum Character {
  cat('Kitty', 0, Color(0xFFFFB46B), Color(0xFFFFE3C4)),
  dog('Puppy', 0, Color(0xFFD9A066), Color(0xFFFFE9CF)),
  bunny('Bunny', 0, Color(0xFFF4F1F8), Color(0xFFFFD6E8)),
  bear('Bear', 0, Color(0xFFB07A4F), Color(0xFFFFE0B8)),
  frog('Froggy', 0, Color(0xFF7BD66B), Color(0xFFD8F7C9)),
  chick('Chick', 0, Color(0xFFFFD84D), Color(0xFFFFF4C2)),
  panda('Panda', 200, Color(0xFFFFFFFF), Color(0xFFD9F2E3)),
  pig('Piggy', 200, Color(0xFFFFA9C0), Color(0xFFFFE1EA)),
  fox('Fox', 250, Color(0xFFFF8A3D), Color(0xFFFFE0C7)),
  penguin('Penguin', 250, Color(0xFF34405E), Color(0xFFD5EBFF)),
  koala('Koala', 300, Color(0xFFA9B2C3), Color(0xFFE3E9F5)),
  owl('Owl', 300, Color(0xFF9C6B4A), Color(0xFFFFE6C4)),
  ghost('Boo', 400, Color(0xFFFFFFFF), Color(0xFFDCD3FF)),
  alien('Alien', 500, Color(0xFF8BE35A), Color(0xFFE2D4FF)),
  robot('Robo', 500, Color(0xFFB9C4D6), Color(0xFFCFEFFF)),
  dino('Dino', 600, Color(0xFF4FC7B0), Color(0xFFD6F5EE)),
  dragon('Dragon', 800, Color(0xFFE8475A), Color(0xFFFFE0A3)),
  unicorn('Unicorn', 900, Color(0xFFFFFFFF), Color(0xFFFFD9F2));

  const Character(this.label, this.price, this.color, this.background);
  final String label;

  /// Coins to unlock it; 0 = free for everyone.
  final int price;

  /// The face colour, and the soft circle behind it.
  final Color color;
  final Color background;

  bool get free => price == 0;
  String get id => 'char.$name';

  /// The character saved under [name]; old saves (shape names) get the cat.
  static Character of(String? name) => values.where((c) => c.name == name).firstOrNull ?? cat;

  static List<Character> get freeOnes => [for (final c in values) if (c.free) c];
}

/// How the character looks right now.
enum Expression { happy, sad, wow }

/// Paints [character] filling [size] (a square), looking [expression].
class CharacterPainter extends CustomPainter {
  CharacterPainter(this.character, {this.expression = Expression.happy, this.background = true});
  final Character character;
  final Expression expression;

  /// The soft round background behind the face.
  final bool background;

  static const _ink = Color(0xFF2B2340);
  static const _blush = Color(0x66FF6F91);
  static const _pink = Color(0xFFFFA3C2);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final full = Offset(s / 2, s / 2);
    if (background) {
      canvas.drawCircle(full, s / 2, Paint()..color = character.background);
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: full, radius: s / 2)));
    }
    final r = s * 0.3;
    final c = Offset(s / 2, s * 0.56);
    final ch = character;
    final fill = Paint()..color = ch.color;
    final dark = Paint()..color = Color.lerp(ch.color, Colors.black, 0.28)!;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.018
      ..color = Color.lerp(ch.color, Colors.black, 0.35)!.withValues(alpha: ch.color.computeLuminance() > 0.85 ? 0.35 : 0.0);

    // Behind the head: ears, horns, spikes.
    switch (ch) {
      case Character.cat:
        _pointyEars(canvas, c, r, fill, Paint()..color = _pink);
      case Character.fox:
        _pointyEars(canvas, c, r, fill, Paint()..color = const Color(0xFF3A2A2A), tall: 1.15);
      case Character.dog:
        break; // floppy ears go in front
      case Character.bunny:
        for (final side in [-1.0, 1.0]) {
          final base = c + Offset(side * r * 0.45, -r * 0.7);
          canvas.save();
          canvas.translate(base.dx, base.dy);
          canvas.rotate(side * 0.18);
          canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.75), width: r * 0.55, height: r * 1.55), fill);
          canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.72), width: r * 0.28, height: r * 1.15), Paint()..color = _pink);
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
        final tuft = Paint()..color = Color.lerp(ch.color, const Color(0xFFFF9A1A), 0.4)!;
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
          final tip = c + Offset(side * r * 0.62, -r * 1.42);
          canvas.drawLine(c + Offset(side * r * 0.3, -r * 0.8), tip, stalk);
          canvas.drawCircle(tip, r * 0.15, Paint()..color = const Color(0xFFFF6FD8));
        }
      case Character.robot:
        final stalk = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.09
          ..color = const Color(0xFF7D8AA0);
        canvas.drawLine(c + Offset(0, -r * 0.9), c + Offset(0, -r * 1.3), stalk);
        canvas.drawCircle(c + Offset(0, -r * 1.36), r * 0.15, Paint()..color = const Color(0xFFFF4D6A));
        for (final side in [-1.0, 1.0]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: c + Offset(side * r * 1.02, 0), width: r * 0.22, height: r * 0.55),
                Radius.circular(r * 0.08)),
            Paint()..color = const Color(0xFF7D8AA0),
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
          // Little wing-ears.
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
        // Mane in rainbow strands behind the head.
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
      case _:
        break;
    }

    // The head.
    switch (ch) {
      case Character.robot:
        final head = RRect.fromRectAndRadius(Rect.fromCircle(center: c, radius: r * 0.95), Radius.circular(r * 0.35));
        canvas.drawRRect(head, fill);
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

    // Face markings.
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
        canvas.drawPath(muzzle, Paint()..color = Colors.white);
      case Character.penguin:
        canvas.drawPath(
          Path()
            ..addOval(Rect.fromCenter(center: c + Offset(-r * 0.3, r * 0.12), width: r * 0.95, height: r * 1.25))
            ..addOval(Rect.fromCenter(center: c + Offset(r * 0.3, r * 0.12), width: r * 0.95, height: r * 1.25)),
          Paint()..color = Colors.white,
        );
      case Character.owl:
        for (final side in [-1.0, 1.0]) {
          canvas.drawCircle(c + Offset(side * r * 0.4, -r * 0.05), r * 0.38, Paint()..color = const Color(0xFFFFF4E0));
        }
      case Character.dog:
        canvas.drawOval(
            Rect.fromCenter(center: c + Offset(r * 0.42, -r * 0.18), width: r * 0.55, height: r * 0.5),
            Paint()..color = Color.lerp(ch.color, Colors.white, 0.6)!);
      case Character.robot:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: c + Offset(0, -r * 0.05), width: r * 1.45, height: r * 0.72), Radius.circular(r * 0.2)),
          Paint()..color = const Color(0xFF26324A),
        );
      case _:
        break;
    }

    // Eyes and mouth.
    final eyeY = ch == Character.frog ? -r * 0.78 : -r * 0.05;
    final eyeX = ch == Character.frog ? r * 0.48 : (ch == Character.alien ? r * 0.36 : r * 0.38);
    _eyes(canvas, c, r, eyeX, eyeY);
    _cheeks(canvas, c, r);
    _mouth(canvas, c, r);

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
        canvas.drawOval(
          Rect.fromCenter(
              center: c + Offset(0, r * 0.2), width: r * (ch == Character.koala ? 0.42 : 0.26), height: r * (ch == Character.koala ? 0.36 : 0.18)),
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
        // Whiskers.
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
          ..lineTo(c.dx, c.dy - r * 1.62)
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
    if (background) canvas.restore();
  }

  void _pointyEars(Canvas canvas, Offset c, double r, Paint fill, Paint inner, {double tall = 1}) {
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

  void _eyes(Canvas canvas, Offset c, double r, double dx, double dy) {
    final ink = Paint()..color = _ink;
    final big = character == Character.alien || character == Character.owl;
    for (final side in [-1.0, 1.0]) {
      final at = c + Offset(side * dx, dy);
      if (character == Character.robot) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: r * 0.3, height: r * 0.24), Radius.circular(r * 0.06)),
          Paint()..color = expression == Expression.sad ? const Color(0xFF6FA8FF) : const Color(0xFF5CF2FF),
        );
        continue;
      }
      if (expression == Expression.happy && !big) {
        // Smiling eyes: little arches.
        final arc = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.11
          ..color = character == Character.panda ? Colors.white : _ink;
        canvas.drawArc(Rect.fromCenter(center: at + Offset(0, r * 0.05), width: r * 0.3, height: r * 0.3), math.pi * 1.1,
            math.pi * 0.8, false, arc);
        continue;
      }
      final w = big ? r * 0.34 : r * 0.2;
      final h = big ? r * 0.38 : (expression == Expression.wow ? r * 0.28 : r * 0.24);
      if (character == Character.panda) canvas.drawOval(Rect.fromCenter(center: at, width: w * 1.5, height: h * 1.4), Paint()..color = Colors.white);
      canvas.drawOval(Rect.fromCenter(center: at, width: w, height: h), ink);
      canvas.drawCircle(at + Offset(-w * 0.18, -h * 0.2), w * 0.2, Paint()..color = Colors.white);
      if (expression == Expression.sad) {
        // Worried brows.
        final brow = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.07
          ..color = _ink;
        canvas.drawLine(at + Offset(-side * w * 0.6, -h * 1.05), at + Offset(side * w * 0.5, -h * 0.8), brow);
      }
    }
  }

  void _cheeks(Canvas canvas, Offset c, double r) {
    if (character == Character.robot) return;
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: c + Offset(side * r * 0.62, r * 0.22), width: r * 0.3, height: r * 0.18),
        Paint()..color = character == Character.ghost ? const Color(0x669B8CFF) : _blush,
      );
    }
  }

  void _mouth(Canvas canvas, Offset c, double r) {
    switch (character) {
      case Character.chick || Character.penguin || Character.owl || Character.pig:
        return; // a beak or a snout instead
      case _:
        break;
    }
    final y = character == Character.dog || character == Character.bear || character == Character.koala ? r * 0.36 : r * 0.3;
    final at = c + Offset(0, y);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.08
      ..color = character == Character.robot ? const Color(0xFF5CF2FF) : _ink;
    switch (expression) {
      case Expression.happy:
        // An open smile with a little tongue.
        final mouth = Path()
          ..moveTo(at.dx - r * 0.2, at.dy - r * 0.03)
          ..quadraticBezierTo(at.dx, at.dy + r * 0.34, at.dx + r * 0.2, at.dy - r * 0.03)
          ..close();
        if (character == Character.robot) {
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
            Paint()..color = character == Character.robot ? const Color(0xFF5CF2FF) : const Color(0xFF7A2E3E));
    }
  }

  @override
  bool shouldRepaint(CharacterPainter old) =>
      old.character != character || old.expression != expression || old.background != background;
}

/// A character in a circle, [size] wide.
class CharacterFace extends StatelessWidget {
  const CharacterFace({super.key, required this.character, required this.size, this.expression = Expression.happy});
  final Character character;
  final double size;
  final Expression expression;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: CharacterPainter(character, expression: expression));
}
