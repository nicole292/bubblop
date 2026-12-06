import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/faces.dart';
import '../progress/cosmetics.dart';
import '../progress/extras.dart';
import 'swatches.dart';

/// A player's picture: a smiling piece in a white circle, inside the frame
/// they chose (bought with coins).
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, required this.avatar, this.frame, required this.size});

  /// A piece shape's name ('ball', 'kitty', …).
  final String avatar;
  final NameFrame? frame;
  final double size;

  static PieceShape shapeOf(String avatar) =>
      PieceShape.values.where((s) => s.name == avatar).firstOrNull ?? PieceShape.ball;

  @override
  Widget build(BuildContext context) {
    final shape = shapeOf(avatar);
    final inner = size * 0.8;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: inner,
            height: inner,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 4, offset: const Offset(0, 2))],
            ),
            alignment: Alignment.center,
            child: SizedBox.square(
              dimension: inner * 0.74,
              child: Stack(
                children: [
                  GlossyBall(color: shape.signature, size: inner * 0.74, shape: shape),
                  CustomPaint(size: Size.square(inner * 0.74), painter: _Face(shape)),
                ],
              ),
            ),
          ),
          CustomPaint(size: Size.square(size), painter: _FramePainter(frame)),
        ],
      ),
    );
  }
}

class _Face extends CustomPainter {
  _Face(this.shape);
  final PieceShape shape;

  @override
  void paint(Canvas canvas, Size size) =>
      paintFace(canvas, size.center(Offset.zero), size.width / 2, Mood.happy, shape: shape, time: 0.5, seed: 2);

  @override
  bool shouldRepaint(_Face old) => old.shape != shape;
}

/// The ring around the picture. No frame: a thin white ring.
class _FramePainter extends CustomPainter {
  _FramePainter(this.frame);
  final NameFrame? frame;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.42;
    final w = size.width * 0.09;
    final rect = Rect.fromCircle(center: c, radius: r);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    switch (frame) {
      case null:
        ring
          ..strokeWidth = w * 0.5
          ..color = Colors.white;
      case NameFrame.gold || NameFrame.crown:
        ring.shader = const SweepGradient(
          colors: [Color(0xFFFFE27A), Color(0xFFF2A900), Color(0xFFFFF3B8), Color(0xFFE09A00), Color(0xFFFFE27A)],
        ).createShader(rect);
      case NameFrame.ice:
        ring.shader = const SweepGradient(
          colors: [Color(0xFFE6F7FF), Color(0xFF7FD0FF), Color(0xFFFFFFFF), Color(0xFF4FB6F0), Color(0xFFE6F7FF)],
        ).createShader(rect);
      case NameFrame.fire:
        ring.shader = const SweepGradient(
          colors: [Color(0xFFFFD23F), Color(0xFFFF6A1A), Color(0xFFE8344E), Color(0xFFFF8A1A), Color(0xFFFFD23F)],
        ).createShader(rect);
      case NameFrame.candy:
        ring.shader = SweepGradient(
          colors: [
            for (var i = 0; i < 12; i++) ...[
              i.isEven ? const Color(0xFFFF6FA5) : Colors.white,
              i.isEven ? const Color(0xFFFF6FA5) : Colors.white,
            ],
          ],
          stops: [
            for (var i = 0; i < 12; i++) ...[i / 12, (i + 1) / 12],
          ],
        ).createShader(rect);
      case NameFrame.rainbow:
        ring.shader = const SweepGradient(
          colors: [
            Color(0xFFFF4757),
            Color(0xFFFFC312),
            Color(0xFF2ED573),
            Color(0xFF1E90FF),
            Color(0xFF9B59F6),
            Color(0xFFFF4757),
          ],
        ).createShader(rect);
    }
    canvas.drawCircle(c, r, ring);
    // Fire licks up around the top.
    if (frame == NameFrame.fire) {
      final flame = Paint()..color = const Color(0xFFFF8A1A);
      for (var i = -2; i <= 2; i++) {
        final a = -math.pi / 2 + i * 0.42;
        final base = c + Offset(math.cos(a), math.sin(a)) * r;
        final tip = c + Offset(math.cos(a), math.sin(a)) * (r + w * (i == 0 ? 1.9 : 1.3));
        final side = Offset(-math.sin(a), math.cos(a)) * w * 0.55;
        canvas.drawPath(
          Path()
            ..moveTo(base.dx + side.dx, base.dy + side.dy)
            ..quadraticBezierTo(tip.dx + side.dx * 0.3, tip.dy, tip.dx, tip.dy)
            ..quadraticBezierTo(tip.dx - side.dx * 0.3, tip.dy, base.dx - side.dx, base.dy - side.dy)
            ..close(),
          flame,
        );
      }
    }
    // Ice: a few sparkles.
    if (frame == NameFrame.ice) {
      final dot = Paint()..color = Colors.white;
      for (final a in [0.3, 2.2, 4.1]) {
        canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * r, w * 0.32, dot);
      }
    }
    // A little crown on top.
    if (frame == NameFrame.crown) {
      final s = size.width * 0.34;
      final top = c.dy - r - s * 0.62;
      final left = c.dx - s / 2;
      final crown = Path()
        ..moveTo(left, top + s * 0.62)
        ..lineTo(left, top + s * 0.18)
        ..lineTo(left + s * 0.27, top + s * 0.4)
        ..lineTo(left + s * 0.5, top)
        ..lineTo(left + s * 0.73, top + s * 0.4)
        ..lineTo(left + s, top + s * 0.18)
        ..lineTo(left + s, top + s * 0.62)
        ..close();
      canvas.drawPath(crown, Paint()..color = const Color(0xFFF2A900));
      canvas.drawPath(
        crown,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.025
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white,
      );
      canvas.drawCircle(Offset(c.dx, top + s * 0.42), s * 0.08, Paint()..color = const Color(0xFFE8344E));
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.frame != frame;
}

/// The pictures a player can choose: the five simple shapes for everyone,
/// and every other shape once it is owned.
List<PieceShape> avatarChoices(bool Function(Cosmetic) owns) => [
      for (final s in PieceShape.values)
        if (s.index <= PieceShape.flower.index ||
            Cosmetics.ofKind(CosmeticKind.shape).any((c) => c.shape == s && owns(c)))
          s,
    ];
