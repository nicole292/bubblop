import 'dart:math' as math;
import 'dart:ui';

/// The winter event: Christmas lights on the board and big buttons, and
/// snow drifts along the bottom of the screen.

/// A string of Christmas lights draped along the top of [box]: a dark
/// green wire hanging in shallow swags between little hooks, with glowing
/// bulbs in red, gold, green and blue. [cell] sets the size.
void paintFairyLights(Canvas canvas, RRect box, double cell) {
  const colors = [
    Color(0xFFFF4D5E),
    Color(0xFFFFC233),
    Color(0xFF3DD07A),
    Color(0xFF4DA8FF),
  ];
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
    canvas.drawCircle(
      Offset(left + i * w, y),
      cell * 0.045,
      Paint()..color = const Color(0xFF175530),
    );
  }
  for (final (at, color) in bulbs) {
    final bw = cell * 0.17;
    final bh = cell * 0.25;
    final socket = Rect.fromCenter(
      center: at + Offset(0, cell * 0.04),
      width: bw * 0.62,
      height: cell * 0.08,
    );
    final bulb = Rect.fromLTWH(
      at.dx - bw / 2,
      socket.bottom - cell * 0.01,
      bw,
      bh,
    );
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
      Rect.fromLTWH(
        bulb.left + bw * 0.2,
        bulb.top + bh * 0.16,
        bw * 0.24,
        bh * 0.3,
      ),
      Paint()..color = const Color(0xB3FFFFFF),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(socket, Radius.circular(cell * 0.02)),
      Paint()..color = const Color(0xFF2E7D4A),
    );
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
      path.quadraticBezierTo(
        (x0 + x1) / 2 + (layer == 0 ? w * 0.04 : -w * 0.03),
        base - bump,
        x1,
        base,
      );
    }
    path
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }
}
