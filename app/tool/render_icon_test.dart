// Renders the app icon images with the game's own ball shader.
//
//   cd app
//   flutter test tool/render_icon_test.dart
//
// Writes to app/assets/icon/:
//   icon.png             1024² full icon (iOS, Windows, store listing)
//   icon_foreground.png  1024² transparent balls only (Android adaptive icon)
//   icon_background.png  1024² sky gradient only (Android adaptive icon)
//
// Then: dart run flutter_launcher_icons

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/game/palette.dart';
import 'package:project_pop/render/orb_sprites.dart';

const size = 1024.0;

void main() {
  testWidgets('render app icon', (tester) async {
    await tester.runAsync(() async {
      final program = await OrbSprites.loadProgram();
      // Large sprites so the icon is crisp at 1024 px.
      final sprites = OrbSprites.bake(200, 1, program);
      final dir = Directory('assets/icon')..createSync(recursive: true);

      Future<void> save(String name, void Function(Canvas) paint) async {
        final recorder = PictureRecorder();
        paint(Canvas(recorder));
        final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
        final bytes = await image.toByteData(format: ImageByteFormat.png);
        File('${dir.path}/$name').writeAsBytesSync(bytes!.buffer.asUint8List());
      }

      await save('icon_background.png', _background);
      await save('icon_foreground.png', (c) => _foreground(c, sprites, scale: 0.86));
      await save('icon.png', (c) {
        _background(c);
        _foreground(c, sprites, scale: 1.0);
      });
      // ignore: avoid_print
      print('Icons written to ${dir.absolute.path} (shader: ${sprites.usesShader})');
    });
  });
}

void _background(Canvas canvas) {
  final rect = const Offset(0, 0) & const Size(size, size);
  // Purple into pink, the game's accent and button colours.
  canvas.drawRect(
    rect,
    Paint()
      ..shader = Gradient.linear(Offset.zero, const Offset(size, size),
          const [Color(0xFF8E6BFF), Color(0xFFB45CF0), Color(0xFFFF6FA3)], const [0, 0.55, 1]),
  );
  // Sun rays turning out from behind the hero ball.
  const centre = Offset(size * 0.5, size * 0.5);
  final ray = Paint()..color = const Color(0x1FFFFFFF);
  for (var i = 0; i < 16; i++) {
    final a = i * math.pi / 8;
    canvas.drawPath(
      Path()
        ..moveTo(centre.dx, centre.dy)
        ..lineTo(centre.dx + math.cos(a - 0.1) * size, centre.dy + math.sin(a - 0.1) * size)
        ..lineTo(centre.dx + math.cos(a + 0.1) * size, centre.dy + math.sin(a + 0.1) * size)
        ..close(),
      ray,
    );
  }
  canvas.drawCircle(centre, size * 0.42,
      Paint()..shader = Gradient.radial(centre, size * 0.42, [const Color(0x66FFF3B8), const Color(0x00FFF3B8)]));
}

/// A cute face on a ball of radius [r] at [c]: shiny eyes, blush and a
/// smile ([open] for a big happy laugh).
void _face(Canvas canvas, Offset c, double r, {bool open = false, bool shiny = true}) {
  const ink = Color(0xFF2B2340);
  for (final side in [-1.0, 1.0]) {
    final at = c + Offset(side * r * 0.36, -r * 0.02);
    if (shiny) {
      canvas.drawOval(Rect.fromCenter(center: at, width: r * 0.27, height: r * 0.34), Paint()..color = ink);
      canvas.drawCircle(at + Offset(-r * 0.05, -r * 0.07), r * 0.07, Paint()..color = Colors.white);
      canvas.drawCircle(at + Offset(r * 0.05, r * 0.07), r * 0.03, Paint()..color = Colors.white);
    } else {
      canvas.drawArc(Rect.fromCenter(center: at + Offset(0, r * 0.05), width: r * 0.3, height: r * 0.3), math.pi * 1.1, math.pi * 0.8,
          false, Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = r * 0.09
            ..color = ink);
    }
    canvas.drawOval(Rect.fromCenter(center: c + Offset(side * r * 0.6, r * 0.2), width: r * 0.3, height: r * 0.17),
        Paint()..color = const Color(0x77FF4F7E));
  }
  final m = c + Offset(0, r * 0.28);
  if (open) {
    final mouth = Path()
      ..moveTo(m.dx - r * 0.2, m.dy - r * 0.02)
      ..quadraticBezierTo(m.dx, m.dy + r * 0.04, m.dx + r * 0.2, m.dy - r * 0.02)
      ..quadraticBezierTo(m.dx + r * 0.18, m.dy + r * 0.3, m.dx, m.dy + r * 0.3)
      ..quadraticBezierTo(m.dx - r * 0.18, m.dy + r * 0.3, m.dx - r * 0.2, m.dy - r * 0.02)
      ..close();
    canvas.drawPath(mouth, Paint()..color = const Color(0xFF7A2E3E));
    canvas.save();
    canvas.clipPath(mouth);
    canvas.drawCircle(m + Offset(0, r * 0.3), r * 0.14, Paint()..color = const Color(0xFFFF7B95));
    canvas.restore();
  } else {
    canvas.drawArc(Rect.fromCenter(center: m + Offset(0, -r * 0.05), width: r * 0.34, height: r * 0.24), math.pi * 0.15, math.pi * 0.7,
        false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.08
          ..color = ink);
  }
}

Path _sparkle(Offset at, double s) {
  final p = Path();
  for (var i = 0; i < 8; i++) {
    final a = -math.pi / 2 + i * math.pi / 4;
    final d = i.isEven ? s : s * 0.3;
    final q = at + Offset(math.cos(a) * d, math.sin(a) * d);
    i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
  }
  return p..close();
}

/// A big smiling ball with two little friends, popping confetti and
/// sparkles. [scale] shrinks the art into the Android adaptive-icon safe
/// zone.
void _foreground(Canvas canvas, OrbSprites sprites, {required double scale}) {
  canvas.save();
  canvas.translate(size / 2, size / 2);
  canvas.scale(scale);
  canvas.translate(-size / 2, -size / 2);

  final r = sprites.radius; // 200 px
  const hero = Offset(size * 0.5, size * 0.47);
  const left = Offset(size * 0.22, size * 0.74);
  const right = Offset(size * 0.78, size * 0.74);
  // Soft shadow under them.
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(size * 0.5, size * 0.9), width: size * 0.78, height: size * 0.08),
    Paint()
      ..color = const Color(0x553A1F80)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
  );
  // The friends, a little behind.
  sprites.draw(canvas, sprites.ball(3), left, sx: 0.62, sy: 0.62);
  _face(canvas, left, r * 0.62, shiny: false);
  sprites.draw(canvas, sprites.ball(2), right, sx: 0.62, sy: 0.62);
  _face(canvas, right, r * 0.62, shiny: false);
  // The hero.
  sprites.draw(canvas, sprites.ball(1), hero, sx: 1.22, sy: 1.22);
  _face(canvas, hero, r * 1.22, open: true);

  // Confetti popping off the top.
  final rnd = math.Random(4);
  final colors = [Palette.balls[0], Colors.white, Palette.balls[3], const Color(0xFFFFE27A), Palette.balls[2]];
  for (var i = 0; i < 10; i++) {
    final a = -math.pi * (0.1 + 0.8 * i / 9) + (rnd.nextDouble() - 0.5) * 0.3;
    final dist = r * (1.55 + rnd.nextDouble() * 0.35);
    final p = hero + Offset(math.cos(a), math.sin(a)) * dist;
    final paint = Paint()..color = colors[i % colors.length];
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(a + rnd.nextDouble() * 2);
    if (i % 3 == 0) {
      canvas.drawCircle(Offset.zero, 17, paint);
    } else {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 48, height: 22), const Radius.circular(10)), paint);
    }
    canvas.restore();
  }
  canvas.drawPath(_sparkle(const Offset(size * 0.84, size * 0.2), 64), Paint()..color = const Color(0xFFFFE27A));
  canvas.drawPath(_sparkle(const Offset(size * 0.15, size * 0.3), 40), Paint()..color = Colors.white);
  canvas.restore();
}

class Colors {
  static const white = Color(0xFFFFFFFF);
}
