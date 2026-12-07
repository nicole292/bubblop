import 'dart:math' as math;
import 'dart:ui';

/// Snow for the winter event: caps on cards and buttons, drifts along the
/// bottom of the screen.

/// A soft cap of snow along the top of [box] (rounded by [radius]): white,
/// hanging over the edge in round lumps, with a faint blue shadow under it.
/// [unit] sets the lump size.
void paintSnowCap(Canvas canvas, RRect box, double unit, {int seed = 3}) {
  final random = math.Random(seed);
  final r = box.tlRadiusX;
  final left = box.left + r * 0.3;
  final right = box.right - r * 0.3;
  final top = box.top - unit * 0.3;
  final path = Path()..moveTo(left, box.top + r * 0.35);
  // Over the rounded corner and along the top, in a soft roll.
  path.cubicTo(box.left, box.top, box.left + r * 0.3, top, box.left + r, top);
  path.lineTo(box.right - r, top);
  path.cubicTo(box.right - r * 0.3, top, box.right, box.top, right, box.top + r * 0.35);
  // Back along the underside in a few big, round lumps.
  final underside = Path()..moveTo(right, box.top + r * 0.35);
  var x = right;
  while (x > left) {
    final w = unit * (1.3 + random.nextDouble() * 0.8);
    final next = math.max(left, x - w);
    final drop = unit * (0.18 + random.nextDouble() * 0.14);
    final y = box.top + unit * 0.12;
    path.cubicTo(x - (x - next) * 0.12, y + drop * 1.3, next + (x - next) * 0.12, y + drop * 1.3, next, y);
    underside.cubicTo(x - (x - next) * 0.12, y + drop * 1.3, next + (x - next) * 0.12, y + drop * 1.3, next, y);
    x = next;
  }
  path.close();
  canvas.drawPath(
    path.shift(Offset(0, unit * 0.1)),
    Paint()
      ..color = const Color(0x4D6E8FC0)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.1),
  );
  final bounds = path.getBounds();
  canvas.drawPath(
    path,
    Paint()
      ..shader = Gradient.linear(
        Offset(0, bounds.top),
        Offset(0, bounds.bottom),
        const [Color(0xFFFFFFFF), Color(0xFFF4F9FF), Color(0xFFDCEAFA)],
        const [0, 0.5, 1],
      ),
  );
  // A little icy shade inside the bottom of the lumps.
  canvas.save();
  canvas.clipPath(path);
  canvas.drawPath(
    underside,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.16
      ..color = const Color(0xFFC6DCF5)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.05),
  );
  canvas.restore();
}

/// A string of Christmas lights draped along the top of [box]: a dark
/// green wire hanging in shallow swags between little hooks, with glowing
/// bulbs in red, gold, green and blue. [cell] sets the size.
void paintFairyLights(Canvas canvas, RRect box, double cell) {
  const colors = [Color(0xFFFF4D5E), Color(0xFFFFC233), Color(0xFF3DD07A), Color(0xFF4DA8FF)];
  final r = box.tlRadiusX;
  final left = box.left + r * 0.55;
  final right = box.right - r * 0.55;
  final y = box.top + cell * 0.02;
  final swags = math.max(3, ((right - left) / (cell * 1.55)).round());
  final w = (right - left) / swags;
  final sag = cell * 0.16;
  final wire = Path()..moveTo(left, y);
  final bulbs = <(Offset, Color)>[];
  var k = 0;
  for (var i = 0; i < swags; i++) {
    final x0 = left + i * w;
    final x1 = x0 + w;
    wire.quadraticBezierTo((x0 + x1) / 2, y + sag * 2, x1, y);
    // Two bulbs on each swag, hanging from the wire.
    for (final t in const [0.3, 0.7]) {
      final px = x0 + w * t;
      final py = y + sag * 2 * 2 * t * (1 - t);
      bulbs.add((Offset(px, py), colors[k++ % colors.length]));
    }
  }
  canvas.drawPath(
    wire,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = cell * 0.045
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF1F6B3A),
  );
  // Hooks where the swags meet.
  for (var i = 0; i <= swags; i++) {
    canvas.drawCircle(Offset(left + i * w, y), cell * 0.045, Paint()..color = const Color(0xFF175530));
  }
  for (final (at, color) in bulbs) {
    final bw = cell * 0.17;
    final bh = cell * 0.25;
    final socket = Rect.fromCenter(center: at + Offset(0, cell * 0.04), width: bw * 0.62, height: cell * 0.08);
    final bulb = Rect.fromLTWH(at.dx - bw / 2, socket.bottom - cell * 0.01, bw, bh);
    // A soft glow, the bulb, a highlight, then the socket.
    canvas.drawCircle(
      bulb.center,
      cell * 0.24,
      Paint()
        ..color = color.withValues(alpha: 0.4)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.12),
    );
    canvas.drawOval(
      bulb,
      Paint()
        ..shader = Gradient.radial(
          bulb.center - Offset(bw * 0.15, bh * 0.15),
          bh * 0.7,
          [Color.lerp(color, const Color(0xFFFFFFFF), 0.45)!, color],
        ),
    );
    canvas.drawOval(
      Rect.fromLTWH(bulb.left + bw * 0.2, bulb.top + bh * 0.16, bw * 0.24, bh * 0.3),
      Paint()..color = const Color(0xB3FFFFFF),
    );
    canvas.drawRRect(RRect.fromRectAndRadius(socket, Radius.circular(cell * 0.02)), Paint()..color = const Color(0xFF2E7D4A));
  }
}

/// Rolling snow drifts across the bottom of [size]: a pale back row and a
/// white front row.
void paintSnowDrifts(Canvas canvas, Size size) {
  final h = size.height;
  final w = size.width;
  for (final (layer, color, height) in [
    (0, const Color(0xCCE3EEFF), 0.085),
    (1, const Color(0xFFFFFFFF), 0.055),
  ]) {
    final base = h * (1 - height);
    final path = Path()..moveTo(0, h);
    path.lineTo(0, base);
    const hills = 4;
    for (var i = 0; i < hills; i++) {
      final x0 = w * i / hills;
      final x1 = w * (i + 1) / hills;
      final bump = h * (0.022 + 0.012 * ((i + layer) % 2));
      path.quadraticBezierTo((x0 + x1) / 2 + (layer == 0 ? w * 0.04 : -w * 0.03), base - bump, x1, base);
    }
    path
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }
}
