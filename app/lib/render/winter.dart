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
  final left = box.left + r * 0.35;
  final right = box.right - r * 0.35;
  final top = box.top - unit * 0.28;
  final path = Path()..moveTo(left, box.top + r * 0.3);
  // Over the rounded corner and along the top.
  path.quadraticBezierTo(box.left + r * 0.1, top, box.left + r, top);
  path.lineTo(box.right - r, top);
  path.quadraticBezierTo(box.right - r * 0.1, top, right, box.top + r * 0.3);
  // Back along the underside in lumps of different sizes.
  var x = right;
  while (x > left) {
    final w = unit * (0.7 + random.nextDouble() * 0.9);
    final next = math.max(left, x - w);
    final drop = unit * (0.18 + random.nextDouble() * 0.32);
    path.quadraticBezierTo((x + next) / 2, box.top + drop * 2, next, box.top + unit * 0.06);
    x = next;
  }
  path.close();
  canvas.drawPath(path.shift(Offset(0, unit * 0.08)), Paint()..color = const Color(0x40A7C4E8));
  canvas.drawPath(path, Paint()..color = const Color(0xFFFFFFFF));
  // A little sparkle of light on top.
  canvas.drawLine(
    Offset(box.left + r * 1.2, top + unit * 0.12),
    Offset(box.left + r * 1.2 + unit * 1.4, top + unit * 0.12),
    Paint()
      ..color = const Color(0xFFE6F2FF)
      ..strokeWidth = unit * 0.1
      ..strokeCap = StrokeCap.round,
  );
}

/// Snow on a light card (the board), where plain white would vanish: a
/// puffy layer along the top that fades from white to icy blue, soft
/// lumps hanging over the edge with a blurred shadow, and a few small
/// icicles. [unit] sets the lump size.
void paintBoardSnow(Canvas canvas, RRect box, double unit, {int seed = 7}) {
  final random = math.Random(seed);
  final r = box.tlRadiusX;
  final top = box.top - unit * 0.22;
  final base = box.top + unit * 0.28;
  // The snow follows the card's rounded corners down a little at each end.
  final left = box.left + r * 0.12;
  final right = box.right - r * 0.12;
  final path = Path()..moveTo(left, box.top + r * 0.55);
  path.cubicTo(box.left - unit * 0.05, box.top + r * 0.1, box.left + r * 0.2, top, box.left + r, top);
  // A gently rolling top.
  var x = box.left + r;
  while (x < box.right - r) {
    final next = math.min(box.right - r, x + unit * (1.6 + random.nextDouble() * 1.2));
    path.quadraticBezierTo((x + next) / 2, top - unit * (0.06 + random.nextDouble() * 0.1), next, top);
    x = next;
  }
  path.cubicTo(box.right - r * 0.2, top, box.right + unit * 0.05, box.top + r * 0.1, right, box.top + r * 0.55);
  // Back along the underside in round lumps; remember the dips for icicles.
  final dips = <Offset>[];
  final underside = Path()..moveTo(right, box.top + r * 0.55);
  x = right;
  while (x > left) {
    final w = unit * (1.1 + random.nextDouble() * 0.9);
    final next = math.max(left, x - w);
    final sag = unit * (0.35 + random.nextDouble() * 0.35);
    final y = base + (next == left || x == right ? -unit * 0.05 : 0);
    path.cubicTo(x - (x - next) * 0.1, y + sag * 1.25, next + (x - next) * 0.1, y + sag * 1.25, next, y);
    underside.cubicTo(x - (x - next) * 0.1, y + sag * 1.25, next + (x - next) * 0.1, y + sag * 1.25, next, y);
    if (next > left + unit && random.nextDouble() < 0.55) dips.add(Offset(next, y));
    x = next;
  }
  path.close();

  // A soft shadow on the card, then the snow itself.
  canvas.drawPath(
    path.shift(Offset(0, unit * 0.16)),
    Paint()
      ..color = const Color(0x808FB4E0)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.16),
  );
  final bounds = path.getBounds();
  canvas.drawPath(
    path,
    Paint()
      ..shader = Gradient.linear(
        Offset(0, bounds.top),
        Offset(0, bounds.bottom),
        const [Color(0xFFFFFFFF), Color(0xFFF2F8FF), Color(0xFFC9DFF7)],
        const [0, 0.45, 1],
      ),
  );
  // Shade inside the bottom of every lump, so each one looks round, and a
  // crisp icy edge so the snow stands out on the white card.
  canvas.save();
  canvas.clipPath(path);
  canvas.drawPath(
    underside,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.3
      ..color = const Color(0xFFB7D3F3)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.08),
  );
  canvas.restore();
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.06
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF9CC0E8),
  );
  // Small icicles hanging from some of the dips between lumps.
  for (final d in dips) {
    final len = unit * (0.35 + random.nextDouble() * 0.4);
    final half = unit * 0.11;
    final icicle = Path()
      ..moveTo(d.dx - half, d.dy - unit * 0.04)
      ..quadraticBezierTo(d.dx - half * 0.3, d.dy + len * 0.6, d.dx, d.dy + len)
      ..quadraticBezierTo(d.dx + half * 0.3, d.dy + len * 0.6, d.dx + half, d.dy - unit * 0.04)
      ..close();
    canvas.drawPath(
      icicle,
      Paint()
        ..shader = Gradient.linear(
          d,
          d + Offset(0, len),
          const [Color(0xFFD6E9FF), Color(0xFF8FBCEB)],
        ),
    );
    canvas.drawCircle(d + Offset(-half * 0.25, len * 0.3), unit * 0.035, Paint()..color = const Color(0xFFFFFFFF));
  }
  // Sparkles of light on the snow.
  final sparkle = Paint()..color = const Color(0xFFA9CBF0);
  for (var i = 0; i < 5; i++) {
    final c = Offset(
      box.left + r + (box.width - 2 * r) * (0.1 + 0.8 * random.nextDouble()),
      top + unit * (0.25 + random.nextDouble() * 0.2),
    );
    final s = unit * (0.07 + random.nextDouble() * 0.05);
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - s * 2)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + s * 2, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s * 2)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - s * 2, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s * 2)
        ..close(),
      sparkle,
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
      path.quadraticBezierTo((x0 + x1) / 2 + (layer == 0 ? w * 0.04 : -w * 0.03), base - bump, x1, base);
    }
    path
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }
}
