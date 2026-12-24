// Renders the app icon images: three big, glossy balls with happy faces, on the
// game's blue-purple.
//
//   cd app
//   flutter test tool/render_icon_test.dart
//
// Writes to app/assets/icon/:
//   icon.png             1024² full icon (iOS, Windows, web, store listing)
//   icon_foreground.png  1024² transparent balls (Android adaptive icon)
//   icon_background.png  1024² sky (Android adaptive icon)
//   icon_splash.png      1024² transparent, smaller balls (launch screen)
//
// Then: dart run flutter_launcher_icons
//       dart run flutter_native_splash:create

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const size = 1024.0;
const middle = Offset(size / 2, size / 2);

enum Mood { laugh, wink, smile }

/// A ball: where, how big, its light, main and shadow colours, and its face.
typedef Ball = ({Offset at, double r, Color light, Color base, Color deep, Mood mood, double tilt});

const List<Ball> balls = [
  (at: Offset(-212, 158), r: 232, light: Color(0xFFFF8A8A), base: Color(0xFFFF3D57), deep: Color(0xFFC4123F), mood: Mood.wink, tilt: -0.12),
  (at: Offset(212, 158), r: 232, light: Color(0xFF7FD0FF), base: Color(0xFF1E8FFF), deep: Color(0xFF0B4FD0), mood: Mood.smile, tilt: 0.12),
  (at: Offset(0, -168), r: 248, light: Color(0xFFFFF08A), base: Color(0xFFFFC414), deep: Color(0xFFF08A00), mood: Mood.laugh, tilt: 0),
];

void main() {
  testWidgets('render app icon', (tester) async {
    await tester.runAsync(() async {
      final dir = Directory('assets/icon')..createSync(recursive: true);

      Future<void> save(String name, void Function(Canvas) paint) async {
        final recorder = ui.PictureRecorder();
        paint(Canvas(recorder));
        final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/$name').writeAsBytesSync(bytes!.buffer.asUint8List());
      }

      await save('icon_background.png', _background);
      // flutter_launcher_icons adds a 16% inset on every side of this one.
      await save('icon_foreground.png', (c) => _scene(c, 0.9));
      // Small enough for the round mask of Android's launch screen.
      await save('icon_splash.png', (c) => _scene(c, 0.6));
      await save('icon.png', (c) {
        _background(c);
        _scene(c, 1.0);
      });
    });
  });
}

void _background(Canvas canvas) {
  const all = Rect.fromLTWH(0, 0, size, size);
  canvas.drawRect(all,
      Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(size * 0.45, size), const [Color(0xFF35C3FF), Color(0xFF5B7CFF), Color(0xFF8A3FF2)], const [0, 0.5, 1]));
  // Soft light from behind the balls.
  canvas.drawRect(all, Paint()..shader = ui.Gradient.radial(const Offset(size / 2, size * 0.42), size * 0.62, const [Color(0x66FFFFFF), Color(0x00FFFFFF)]));
}

void _scene(Canvas canvas, double scale) {
  canvas.save();
  canvas.translate(middle.dx, middle.dy + 10 * scale);
  canvas.scale(scale);

  // One soft shadow under all three.
  final all = balls.fold(Path(), (p, b) => Path.combine(PathOperation.union, p, Path()..addOval(Rect.fromCircle(center: b.at, radius: b.r))));
  canvas.drawPath(
    all.shift(const Offset(0, 28)),
    Paint()
      ..color = const Color(0x8C2A0F80)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
  );

  for (final b in balls) {
    // Its soft shadow on the balls already drawn behind it.
    final behind = Path();
    for (final other in balls.take(balls.indexOf(b))) {
      behind.addOval(Rect.fromCircle(center: other.at, radius: other.r));
    }
    canvas.save();
    canvas.clipPath(behind);
    canvas.drawCircle(
      b.at + const Offset(0, 20),
      b.r,
      Paint()
        ..color = const Color(0x803A0A50)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
    );
    canvas.restore();
    _ball(canvas, b);
  }
  canvas.restore();
}

void _ball(Canvas canvas, Ball b) {
  final r = b.r;
  final round = Path()..addOval(Rect.fromCircle(center: b.at, radius: r));
  canvas.save();
  canvas.clipPath(round);
  canvas.translate(b.at.dx, b.at.dy);
  final box = Rect.fromCircle(center: Offset.zero, radius: r);
  // Body: lit from the top left, deep colour at the bottom right.
  canvas.drawRect(box,
      Paint()..shader = ui.Gradient.radial(Offset(-r * 0.3, -r * 0.42), r * 1.6, [b.light, b.base, b.base, b.deep], const [0, 0.38, 0.6, 1]));
  // Light bouncing back up along the bottom edge.
  canvas.drawCircle(
    Offset.zero,
    r * 0.93,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.09
      ..shader = ui.Gradient.linear(Offset(-r * 0.2, r * 0.35), Offset(r * 0.1, r), [b.light.withValues(alpha: 0), b.light.withValues(alpha: 0.85)])
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.035),
  );
  // The shine: a big soft gleam, then a crisp highlight and a dot.
  canvas.drawOval(Rect.fromLTRB(-r * 0.78, -r * 0.95, r * 0.78, -r * 0.1),
      Paint()..shader = ui.Gradient.linear(Offset(0, -r * 0.95), Offset(0, -r * 0.15), const [Color(0x8CFFFFFF), Color(0x00FFFFFF)]));
  canvas.save();
  canvas.rotate(-0.72);
  canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.76), width: r * 0.5, height: r * 0.2), Paint()..color = const Color(0xF2FFFFFF));
  canvas.drawCircle(Offset(-r * 0.4, -r * 0.66), r * 0.055, Paint()..color = const Color(0xE6FFFFFF));
  canvas.restore();
  canvas.rotate(b.tilt);
  _face(canvas, r, b);
  canvas.restore();
}

void _face(Canvas canvas, double r, Ball b) {
  const ink = Color(0xFF2A1740);
  Paint line(double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = r * w
    ..color = ink;
  // Low on the ball and close together: that's what makes a face cute.
  for (final side in [-1.0, 1.0]) {
    final eye = Offset(side * r * 0.36, r * 0.1);
    canvas.drawOval(Rect.fromCenter(center: Offset(side * r * 0.64, r * 0.38), width: r * 0.28, height: r * 0.17), Paint()..color = Color.lerp(b.base, const Color(0xFFFF2F7A), 0.62)!.withValues(alpha: b.mood == Mood.wink ? 0 : 0.75));
    if (b.mood == Mood.wink) {
      canvas.drawOval(Rect.fromCenter(center: Offset(side * r * 0.64, r * 0.38), width: r * 0.28, height: r * 0.17), Paint()..color = const Color(0x80FFB3C8));
    }
    if (b.mood == Mood.wink && side > 0) {
      canvas.drawArc(Rect.fromCenter(center: eye + Offset(0, r * 0.07), width: r * 0.34, height: r * 0.32), math.pi * 1.08, math.pi * 0.84, false, line(0.085));
      continue;
    }
    canvas.drawOval(Rect.fromCenter(center: eye, width: r * 0.34, height: r * 0.44), Paint()..color = ink);
    canvas.drawOval(Rect.fromCenter(center: eye + Offset(0, r * 0.11), width: r * 0.23, height: r * 0.17), Paint()..color = const Color(0xFF7A4FB5));
    canvas.drawCircle(eye + Offset(-r * 0.055, -r * 0.09), r * 0.09, Paint()..color = Colors.white);
    canvas.drawCircle(eye + Offset(r * 0.07, r * 0.09), r * 0.042, Paint()..color = Colors.white);
  }
  if (b.mood == Mood.laugh) {
    final mouth = Path()
      ..moveTo(-r * 0.2, r * 0.36)
      ..quadraticBezierTo(0, r * 0.4, r * 0.2, r * 0.36)
      ..cubicTo(r * 0.2, r * 0.74, -r * 0.2, r * 0.74, -r * 0.2, r * 0.36)
      ..close();
    canvas.drawPath(mouth, Paint()..color = const Color(0xFF8A1538));
    canvas.save();
    canvas.clipPath(mouth);
    canvas.drawOval(Rect.fromCenter(center: Offset(0, r * 0.64), width: r * 0.3, height: r * 0.2), Paint()..color = const Color(0xFFFF7D9C));
    canvas.restore();
    canvas.drawPath(mouth, line(0.045)..strokeJoin = StrokeJoin.round);
  } else {
    canvas.drawArc(Rect.fromCenter(center: Offset(0, r * 0.36), width: r * 0.28, height: r * 0.24), math.pi * 0.1, math.pi * 0.8, false, line(0.075));
  }
}
