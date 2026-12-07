// Renders the app icon images: Blop, Bubblop's own character, cheering as
// it pops out of a bubble, with game balls dropping in around it.
//
//   cd app
//   flutter test tool/render_icon_test.dart
//
// Writes to app/assets/icon/:
//   icon.png             1024² full icon (iOS, Windows, web, store listing)
//   icon_foreground.png  1024² transparent Blop and friends (Android adaptive icon, splash)
//   icon_background.png  1024² sky, rays, bubbles and ball stacks (Android adaptive icon)
//
// Then: dart run flutter_launcher_icons

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/game/palette.dart';
import 'package:project_pop/render/orb_sprites.dart';
import 'package:project_pop/ui/avatar_maker.dart';
import 'dart:ui' as ui;

const size = 1024.0;
const hero = Offset(size * 0.5, size * 0.53);

void main() {
  testWidgets('render app icon', (tester) async {
    await tester.runAsync(() async {
      final program = await OrbSprites.loadProgram();
      // Large sprites so the icon is crisp at 1024 px.
      final sprites = OrbSprites.bake(200, 1, program);
      final dir = Directory('assets/icon')..createSync(recursive: true);

      Future<void> save(String name, void Function(Canvas) paint) async {
        final recorder = ui.PictureRecorder();
        paint(Canvas(recorder));
        final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/$name').writeAsBytesSync(bytes!.buffer.asUint8List());
      }

      await save('icon_background.png', (c) => _background(c, sprites));
      await save('icon_foreground.png', (c) => _foreground(c, sprites, scale: 0.78));
      await save('icon.png', (c) {
        _background(c, sprites);
        _foreground(c, sprites, scale: 1.0);
      });
      // ignore: avoid_print
      print('Icons written to ${dir.absolute.path} (shader: ${sprites.usesShader})');
    });
  });
}

Path _sparkle(Offset at, double s, {double dent = 0.3}) {
  final p = Path();
  for (var i = 0; i < 8; i++) {
    final a = -math.pi / 2 + i * math.pi / 4;
    final d = i.isEven ? s : s * dent;
    final q = at + Offset(math.cos(a) * d, math.sin(a) * d);
    i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
  }
  return p..close();
}

/// A see-through bubble: a soft rim and a shine.
void _bubble(Canvas canvas, Offset c, double r, {double alpha = 1}) {
  canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(c, r, [Colors.white.withValues(alpha: 0.02 * alpha), Colors.white.withValues(alpha: 0.28 * alpha)], [0.6, 1]));
  canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05
        ..color = Colors.white.withValues(alpha: 0.45 * alpha));
  canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.7), math.pi * 1.1, math.pi * 0.35, false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.12
        ..color = Colors.white.withValues(alpha: 0.75 * alpha));
}

/// A little face on a ball of radius [r]: happy closed eyes or shiny ones.
void _face(Canvas canvas, Offset c, double r, {bool shiny = false, bool oh = false}) {
  const ink = Color(0xFF2B2340);
  for (final side in [-1.0, 1.0]) {
    final at = c + Offset(side * r * 0.36, -r * 0.02);
    if (shiny) {
      canvas.drawOval(Rect.fromCenter(center: at, width: r * 0.27, height: r * 0.34), Paint()..color = ink);
      canvas.drawCircle(at + Offset(-r * 0.05, -r * 0.07), r * 0.07, Paint()..color = Colors.white);
    } else {
      canvas.drawArc(Rect.fromCenter(center: at + Offset(0, r * 0.05), width: r * 0.3, height: r * 0.3), math.pi * 1.1, math.pi * 0.8, false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = r * 0.09
            ..color = ink);
    }
    canvas.drawOval(Rect.fromCenter(center: c + Offset(side * r * 0.6, r * 0.22), width: r * 0.3, height: r * 0.17), Paint()..color = const Color(0x77FF4F7E));
  }
  final m = c + Offset(0, r * 0.3);
  if (oh) {
    canvas.drawOval(Rect.fromCenter(center: m, width: r * 0.2, height: r * 0.26), Paint()..color = const Color(0xFF7A2E3E));
  } else {
    canvas.drawArc(Rect.fromCenter(center: m + Offset(0, -r * 0.05), width: r * 0.34, height: r * 0.24), math.pi * 0.15, math.pi * 0.7, false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.08
          ..color = ink);
  }
}

void _background(Canvas canvas, OrbSprites sprites) {
  final rect = Offset.zero & const Size(size, size);
  // Purple sky into pink, the game's accent and button colours.
  canvas.drawRect(
    rect,
    Paint()
      ..shader = ui.Gradient.linear(const Offset(0, 0), const Offset(size * 0.4, size),
          const [Color(0xFF6A4BE0), Color(0xFF9B5CF6), Color(0xFFE85FB0), Color(0xFFFF8A7A)], const [0, 0.45, 0.8, 1]),
  );
  // A warm glow and sun rays turning out from Blop.
  canvas.drawCircle(hero, size * 0.55,
      Paint()..shader = ui.Gradient.radial(hero, size * 0.55, [const Color(0x88FFF3B8), const Color(0x22FFC2E8), const Color(0x00FFC2E8)], [0, 0.5, 1]));
  for (var i = 0; i < 24; i++) {
    final a = i * math.pi / 12 + 0.05;
    canvas.drawPath(
      Path()
        ..moveTo(hero.dx, hero.dy)
        ..lineTo(hero.dx + math.cos(a - 0.065) * size, hero.dy + math.sin(a - 0.065) * size)
        ..lineTo(hero.dx + math.cos(a + 0.065) * size, hero.dy + math.sin(a + 0.065) * size)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: i.isEven ? 0.11 : 0.05),
    );
  }
  // Bubbles floating at different depths.
  final rnd = math.Random(12);
  for (var i = 0; i < 16; i++) {
    final at = Offset(rnd.nextDouble() * size, rnd.nextDouble() * size * 0.82);
    if ((at - hero).distance < size * 0.3) continue;
    _bubble(canvas, at, 14 + rnd.nextDouble() * 46, alpha: 0.5 + rnd.nextDouble() * 0.5);
  }
  // Twinkles.
  for (final (x, y, s) in const [(0.1, 0.12, 16.0), (0.9, 0.42, 12.0), (0.3, 0.06, 10.0), (0.62, 0.1, 9.0), (0.06, 0.55, 10.0)]) {
    canvas.drawPath(_sparkle(Offset(size * x, size * y), s), Paint()..color = Colors.white.withValues(alpha: 0.8));
  }
  // Stacks of game balls in the bottom corners, like the board.
  const k = 0.34;
  final r = sprites.radius * k;
  for (final (x, y, i, face) in [
    (0.05, 0.955, 0, false),
    (0.185, 0.96, 3, true),
    (0.115, 0.845, 2, false),
    (0.95, 0.955, 4, false),
    (0.815, 0.96, 1, true),
    (0.885, 0.845, 0, false),
  ]) {
    final at = Offset(size * x, size * y);
    sprites.draw(canvas, sprites.ball(i % Palette.balls.length), at, sx: k, sy: k);
    if (face) _face(canvas, at, r);
  }
  // A soft vignette.
  canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(const Offset(size / 2, size / 2), size * 0.75, [const Color(0x00000000), const Color(0x00000000), const Color(0x552A1466)],
            [0, 0.6, 1]));
}

/// Blop cheering as it pops out of a bubble: a glowing burst, bubble shards
/// and droplets flying, game balls dropping in, confetti. [scale] shrinks
/// the art into the Android adaptive-icon safe zone.
void _foreground(Canvas canvas, OrbSprites sprites, {required double scale}) {
  canvas.save();
  canvas.translate(size / 2, size / 2);
  canvas.scale(scale);
  canvas.translate(-size / 2, -size / 2);

  const blopR = 215.0;

  // The pop: a soft, glowing star burst.
  final burst = Path();
  for (var i = 0; i < 28; i++) {
    final a = -math.pi / 2 + i * math.pi / 14;
    final d = i.isEven ? 395.0 : 318.0;
    final q = hero + Offset(math.cos(a) * d, math.sin(a) * d);
    i == 0 ? burst.moveTo(q.dx, q.dy) : burst.lineTo(q.dx, q.dy);
  }
  burst.close();
  canvas.drawPath(burst, Paint()..shader = ui.Gradient.radial(hero, 395, [const Color(0xFFFFFBE6), const Color(0xFFFFE27A), const Color(0x00FFC94D)], [0, 0.6, 1]));

  // The bubble Blop just popped out of: curved shards and droplets.
  final shard = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 18
    ..color = Colors.white.withValues(alpha: 0.9);
  for (final (a, sweep, d) in const [(-2.55, 0.5, 330.0), (-1.75, 0.35, 345.0), (-0.95, 0.45, 335.0), (0.15, 0.32, 340.0), (2.75, 0.38, 335.0)]) {
    canvas.drawArc(Rect.fromCircle(center: hero, radius: d), a, sweep, false, shard);
  }
  for (final (a, d, s) in const [(-2.9, 390.0, 16.0), (-2.2, 400.0, 11.0), (-1.3, 405.0, 14.0), (-0.6, 395.0, 10.0), (0.45, 380.0, 13.0), (2.4, 385.0, 12.0)]) {
    final at = hero + Offset(math.cos(a), math.sin(a)) * d;
    canvas.drawCircle(at, s, Paint()..color = Colors.white);
    canvas.drawCircle(at + Offset(-s * 0.3, -s * 0.3), s * 0.35, Paint()..color = const Color(0xFFBDE8FF));
  }

  // A shadow under Blop.
  canvas.drawOval(
    Rect.fromCenter(center: hero + const Offset(0, blopR + 42), width: blopR * 1.7, height: 52),
    Paint()
      ..color = const Color(0x663A1F80)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
  );

  // Blop.
  const look = AvatarLook(skin: Skin.sky, pose: Pose.cheer, mouth: Mouth.laugh, eyes: EyeStyle.big, marking: Marking.belly, cheeks: Cheeks.blush);
  AvatarArt.drawBlop(canvas, hero, blopR, look);

  // Game balls dropping in, with speed lines.
  final r = sprites.radius;
  for (final (at, k, i, shiny) in [
    (const Offset(size * 0.83, size * 0.16), 0.48, 1, true),
    (const Offset(size * 0.15, size * 0.24), 0.4, 3, false),
    (const Offset(size * 0.64, size * 0.1), 0.26, 0, false),
  ]) {
    final speed = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * k * 0.16
      ..color = Colors.white.withValues(alpha: 0.7);
    for (final dx in [-0.45, 0.0, 0.45]) {
      final x = at.dx + dx * r * k;
      final len = (dx == 0 ? 1.4 : 0.9) * r * k;
      canvas.drawLine(Offset(x, at.dy - r * k * 1.25), Offset(x, at.dy - r * k * 1.25 - len), speed);
    }
    sprites.draw(canvas, sprites.ball(i), at, sx: k, sy: k);
    _face(canvas, at, r * k, shiny: shiny, oh: shiny);
  }

  // Confetti popping out.
  final rnd = math.Random(9);
  final colors = [Palette.balls[0], Colors.white, Palette.balls[3], const Color(0xFFFFE27A), Palette.balls[2], const Color(0xFFFF8FC8)];
  for (var i = 0; i < 16; i++) {
    final a = -math.pi * (0.02 + 0.96 * i / 15) + (rnd.nextDouble() - 0.5) * 0.25;
    final dist = 300 + rnd.nextDouble() * 130;
    final p = hero + Offset(math.cos(a), math.sin(a)) * dist;
    final paint = Paint()..color = colors[i % colors.length];
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(a + rnd.nextDouble() * 2);
    switch (i % 4) {
      case 0:
        canvas.drawCircle(Offset.zero, 13, paint);
      case 1:
        canvas.drawPath(_sparkle(Offset.zero, 22, dent: 0.4), paint);
      default:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 40, height: 17), const Radius.circular(8)), paint);
    }
    canvas.restore();
  }
  // Big sparkles.
  canvas.drawPath(_sparkle(const Offset(size * 0.3, size * 0.13), 46), Paint()..color = const Color(0xFFFFE27A));
  canvas.drawPath(_sparkle(const Offset(size * 0.87, size * 0.6), 34), Paint()..color = Colors.white);
  canvas.drawPath(_sparkle(const Offset(size * 0.12, size * 0.62), 26), Paint()..color = const Color(0xFFFFE27A));
  canvas.restore();
}
