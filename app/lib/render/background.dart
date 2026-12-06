import 'dart:math' as math;
import 'dart:ui';

import '../game/palette.dart';
import '../game/season.dart';
import 'winter.dart';

class _Bubble {
  double x = 0, y = 0, r = 10, speed = 10, phase = 0;
}

/// The sky behind everything (a night sky in dark mode): a cheerful gradient, a few large soft
/// colour blobs and bubbles floating slowly upward. Calm enough not to compete with the board.
class SkyBackground {
  final _random = math.Random(7);
  Size _size = Size.zero;
  Image? _blobs;
  Paint? _gradient;
  final List<_Bubble> _bubbles = [];
  final _blobPaint = Paint()..filterQuality = FilterQuality.medium;
  final _bubbleFill = Paint();
  final _bubbleRim = Paint()..style = PaintingStyle.stroke;
  double _time = 0;

  /// Snowflakes in the winter event ([Season.winter]): x, y, size, speed.
  final List<List<double>> _flakes = [];
  final _snow = Paint();

  void resize(Size size) {
    if (size == _size || size.isEmpty) return;
    _size = size;
    restyle();
    _bubbles.clear();
    for (var i = 0; i < 6; i++) {
      _bubbles.add(_reset(_Bubble(), anywhere: true));
    }
    _flakes.clear();
    if (Season.winter) {
      for (var i = 0; i < 50; i++) {
        _flakes.add(_flake(anywhere: true));
      }
    }
  }

  /// Repaints the gradient and colour patches in the current sky colours
  /// ([Palette.apply]) and light or dark mode.
  void restyle() {
    if (_size.isEmpty) return;
    _gradient = Paint()
      ..shader = Gradient.linear(
        Offset.zero,
        Offset(_size.width * 0.3, _size.height),
        [Palette.skyTop, Palette.skyMid, Palette.skyBottom],
        const [0, 0.5, 1],
      );
    _blobs?.dispose();
    _blobs = _bakeBlobs(_size);
  }

  _Bubble _reset(_Bubble b, {bool anywhere = false}) {
    final r = 5 + math.pow(_random.nextDouble(), 2) * 16;
    return b
      ..r = r.toDouble()
      ..x = _random.nextDouble() * _size.width
      ..y = anywhere ? _random.nextDouble() * _size.height : _size.height + r + 10
      ..speed = 8 + _random.nextDouble() * 14
      ..phase = _random.nextDouble() * math.pi * 2;
  }

  List<double> _flake({bool anywhere = false}) => [
        _random.nextDouble() * _size.width,
        anywhere ? _random.nextDouble() * _size.height : -10,
        1.5 + _random.nextDouble() * 3,
        18 + _random.nextDouble() * 30,
      ];

  void update(double dt) {
    _time += dt;
    for (var i = 0; i < _flakes.length; i++) {
      final f = _flakes[i];
      f[1] += f[3] * dt;
      if (f[1] > _size.height + 10) _flakes[i] = _flake();
    }
    for (final b in _bubbles) {
      b.y -= b.speed * dt;
      if (b.y < -b.r - 10) _reset(b);
    }
  }

  void render(Canvas canvas) {
    if (_size.isEmpty) return;
    canvas.drawRect(Offset.zero & _size, _gradient!);

    final blobs = _blobs;
    if (blobs != null) {
      final drift = Offset(math.sin(_time * 0.07) * 14, math.cos(_time * 0.05) * 10);
      canvas.drawImageRect(
        blobs,
        Rect.fromLTWH(0, 0, blobs.width.toDouble(), blobs.height.toDouble()),
        (Offset.zero & _size).inflate(24).shift(drift),
        _blobPaint,
      );
    }

    if (Palette.dark) _paintStars(canvas);

    // Winter: gentle snow, swaying a little as it falls.
    for (final f in _flakes) {
      _snow.color = Color.fromRGBO(255, 255, 255, 0.55 + f[2] * 0.1);
      canvas.drawCircle(Offset(f[0] + math.sin(_time * 0.9 + f[3]) * 10, f[1]), f[2], _snow);
    }
    if (Season.winter) paintSnowDrifts(canvas, _size);

    for (final b in _bubbles) {
      final c = Offset(b.x + math.sin(_time * 0.8 + b.phase) * 8, b.y);
      _bubbleFill.color = const Color(0x14FFFFFF);
      canvas.drawCircle(c, b.r, _bubbleFill);
      _bubbleRim
        ..strokeWidth = math.max(1, b.r * 0.08)
        ..color = const Color(0x38FFFFFF);
      canvas.drawCircle(c, b.r, _bubbleRim);
      _bubbleFill.color = const Color(0x66FFFFFF);
      canvas.drawCircle(c.translate(-b.r * 0.35, -b.r * 0.35), b.r * 0.18, _bubbleFill);
    }
  }

  /// Night only: small stars scattered over the sky (fixed places, so they
  /// don't jump on resize), each twinkling at its own pace.
  void _paintStars(Canvas canvas) {
    final random = math.Random(11);
    for (var i = 0; i < 46; i++) {
      final p = Offset(random.nextDouble() * _size.width, random.nextDouble() * _size.height);
      final r = 0.6 + random.nextDouble() * 1.4;
      final speed = 0.6 + random.nextDouble() * 1.6;
      final twinkle = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(_time * speed + i * 1.7));
      _starPaint.color = Color.fromRGBO(255, 255, 255, 0.85 * twinkle);
      canvas.drawCircle(p, r, _starPaint);
      // A few bigger ones get a soft cross of light.
      if (i % 9 == 0) {
        _starPaint.color = Color.fromRGBO(220, 225, 255, 0.35 * twinkle);
        canvas.drawRect(Rect.fromCenter(center: p, width: r * 7, height: 0.8), _starPaint);
        canvas.drawRect(Rect.fromCenter(center: p, width: 0.8, height: r * 7), _starPaint);
      }
    }
  }

  final _starPaint = Paint();

  /// Big soft patches of colour, rendered once at quarter resolution.
  Image _bakeBlobs(Size size) {
    const scale = 0.25;
    final w = math.max(1, (size.width * scale).round());
    final h = math.max(1, (size.height * scale).round());
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    void blob(double fx, double fy, double radius, Color color) {
      final c = Offset(fx * w, fy * h);
      final r = radius * w;
      canvas.drawCircle(c, r, Paint()..shader = Gradient.radial(c, r, [color, color.withValues(alpha: 0)]));
    }

    if (Palette.dark) {
      // Night: faint nebula glows in violet, pink and blue.
      blob(0.1, 0.12, 0.8, const Color(0x335A7BFF));
      blob(1.0, 0.38, 0.75, const Color(0x2EC25CFF));
      blob(0.0, 0.78, 0.8, const Color(0x2640C8FF));
      blob(0.95, 0.98, 0.75, const Color(0x33FF5CA8));
    } else {
      blob(0.05, 0.08, 0.75, const Color(0x55FFFFFF));
      blob(1.0, 0.30, 0.7, const Color(0x40FF8FD1));
      blob(0.0, 0.75, 0.8, const Color(0x3D6CF0E0));
      blob(0.95, 0.95, 0.7, const Color(0x40FFB36B));
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    return image;
  }

  void dispose() {
    _blobs?.dispose();
  }
}
