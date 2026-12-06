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
