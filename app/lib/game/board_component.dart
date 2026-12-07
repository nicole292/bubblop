import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:pop_core/pop_core.dart';

import '../render/orb_sprites.dart';
import 'board_layout.dart';
import 'dev_options.dart';
import 'faces.dart';
import 'season.dart';
import '../render/winter.dart';
import 'orb_painter.dart';
import 'palette.dart';
import 'pop_game.dart';
import 'timings.dart';
import 'visual_orb.dart';

/// Draws the whole canvas: background, board card (board, rise meter and
/// next-row tray), balls and effects. Reads state; never changes it.
class BoardComponent extends Component {
  BoardComponent(this.game);

  final PopGame game;

  // The parts of the board that never move are baked into one image per
  // layout (and light or dark mode), so a frame draws them with a single
  // image copy.
  Image? _static;
  (Rect, double)? _staticFor;
  bool? _staticDark;
  Rect _staticBounds = Rect.zero;

  final _fill = Paint();
  final _stroke = Paint()..style = PaintingStyle.stroke;
  final _imagePaint = Paint()..filterQuality = FilterQuality.medium;

  @override
  void onRemove() {
    _static?.dispose();
    super.onRemove();
  }

  @override
  void render(Canvas canvas) {
    final layout = game.layout;
    final sprites = game.sprites;
    if (!DevOptions.skip('bg')) game.background.render(canvas);
    if (layout == null || sprites == null) return;

    final rules = game.rules;
    final board = rules.board;
    final rect = layout.rect;
    final cell = layout.cell;
    final aim = rules.isOver ? null : game.aimColumn;
    final time = game.time;

    canvas.save();
    if (game.shake > 0) {
      canvas.translate(math.sin(time * 90) * game.shake, math.cos(time * 77) * game.shake * 0.6);
    }

    if (!DevOptions.skip('board')) {
      _ensureStatic(layout);
      final image = _static!;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        _staticBounds,
        _imagePaint,
      );
      _paintPulse(canvas, layout);
      _paintFever(canvas, layout);
      _paintDanger(canvas, layout, board);
    }

    // Aim: a soft lane of the held ball's colour (fiery for a bomb).
    if (aim != null) {
      final lane = layout.lane(aim).deflate(cell * 0.06);
      final color = game.bombArmed ? const Color(0xFFFF8A1A) : Palette.balls[rules.currentColor];
      _fill.shader = Gradient.linear(lane.topCenter, lane.bottomCenter, [
        color.withValues(alpha: 0.22),
        color.withValues(alpha: 0.08),
      ]);
      canvas.drawRRect(RRect.fromRectAndRadius(lane, Radius.circular(cell * 0.45)), _fill);
      _fill.shader = null;
    }

    if (!DevOptions.skip('dock')) {
      // A puzzle level's rows never rise: no countdown, no next row.
      if (rules.config.rowsRise) {
        _paintMeter(canvas, layout);
        _paintDockBalls(canvas, layout, sprites);
      }
    }

    canvas.save();
    // Hide balls below the floor while a new row slides up.
    canvas.clipRect(Rect.fromLTRB(rect.left - cell, layout.wellTop, rect.right + cell, rect.bottom));

    // Landing guide: a faint ghost ball inside a dashed-feeling ring. Hidden
    // while a move is still animating: the rules board is already ahead of
    // the picture then, so the ring would float above the settling balls.
    if (aim != null && game.phases.isIdle && game.bombArmed) {
      // The square the bomb will clear.
      final row = math.min(board.height(aim), layout.rows - 1);
      final pulse = 0.6 + 0.4 * math.sin(time * 8);
      final a = layout.center(aim - 1.5, row + 1.5), b = layout.center(aim + 1.5, row - 1.5);
      final square = Rect.fromPoints(a, b).intersect(layout.rect.inflate(cell * 0.04));
      _fill.color = const Color(0xFFFF8A1A).withValues(alpha: 0.14 * pulse);
      canvas.drawRRect(RRect.fromRectAndRadius(square, Radius.circular(cell * 0.3)), _fill);
      _stroke
        ..strokeWidth = cell * 0.05
        ..color = const Color(0xFFFF8A1A).withValues(alpha: 0.8 * pulse);
      canvas.drawRRect(RRect.fromRectAndRadius(square, Radius.circular(cell * 0.3)), _stroke);
      sprites.draw(canvas, sprites.bomb, layout.center(aim.toDouble(), row.toDouble()), alpha: 0.5);
    } else if (aim != null && game.phases.isIdle) {
      final row = rules.landingRow(aim);
      if (row != null) {
        final color = Palette.balls[rules.currentColor];
        final at = layout.center(aim.toDouble(), row.toDouble());
        final pulse = 0.7 + 0.3 * math.sin(time * 6);
        sprites.draw(canvas, sprites.ball(rules.currentColor), at, alpha: 0.32);
        _stroke
          ..strokeWidth = cell * 0.05
          ..color = color.withValues(alpha: 0.85 * pulse);
        canvas.drawCircle(at, sprites.radius * 1.02, _stroke);
      }
    }

    final scene = game.scene;
    // Character pieces have their own faces drawn on.
    final faces = game.settings.faces && !Palette.shape.isCharacter;
    final centers = <VisualOrb, Offset>{};
    final moods = <VisualOrb, Mood?>{};
    for (final orb in scene.orbs) {
      var c = layout.center(orb.col + orb.dx, orb.row + orb.dy);
      if (scene.shakeTime > 0 && orb.col.round() == scene.shakeColumn) {
        final t = scene.shakeTime / Timings.shake;
        c = c.translate(math.sin(t * math.pi * 6) * cell * 0.08 * t, 0);
      }
      final mood = faces ? _moodOf(orb, board, aim) : null;
      // Happy balls hop; scared ones tremble.
      if (mood == Mood.happy) {
        c = c.translate(0, -(math.sin(time * 11 + orb.seed) * 0.5 + 0.5) * cell * 0.06 * math.min(1, game.cheer));
      } else if (mood == Mood.scared) {
        c = c.translate(math.sin(time * 45 + orb.seed) * cell * 0.012, 0);
      }
      centers[orb] = c;
      moods[orb] = mood;
    }
    if (!DevOptions.skip('orbs')) {
      for (final e in centers.entries) {
        paintOrbShadow(canvas, sprites, e.value, e.key);
      }
      for (final e in centers.entries) {
        final orb = e.key;
        // Idle eyes follow the aim, or glance up at where the next ball comes from.
        final look = aim == null
            ? Offset(math.sin(time * 0.6 + orb.seed) * 0.6, -0.4)
            : Offset(((aim - orb.col) * 0.6).clamp(-1.0, 1.0), -0.6);
        paintOrb(canvas, sprites, e.value, orb, mood: moods[orb], look: look, time: time, shape: Palette.shape);
      }
    }
    canvas.restore();

    if (!DevOptions.skip('fx')) game.effects.render(canvas);
    canvas.restore();
  }

  /// How [orb] feels: sad after a lost round, excited just before it pops,
  /// happy after a chain, scared near the top or beside an aimed bomb,
  /// otherwise idle. Shells sleep (orb_painter.dart).
  Mood _moodOf(VisualOrb orb, Board board, int? aim) {
    if (!orb.cell.isOrb && orb.cell.kind != CellKind.shell) return Mood.idle;
    if (game.sad) return Mood.sad;
    if (orb.glow > 0) return Mood.excited;
    if (game.cheer > 0) return Mood.happy;
    final col = orb.col.round();
    if (col >= 0 && col < board.columns && board.height(col) >= board.rows - 2) return Mood.scared;
    if (game.bombArmed && aim != null && (col - aim).abs() <= 1) {
      final row = math.min(board.height(aim), board.rows - 1);
      if ((orb.row.round() - row).abs() <= 1) return Mood.scared;
    }
    return Mood.idle;
  }

  /// During Fever the card's edge glows orange and flickers like a flame.
  void _paintFever(Canvas canvas, BoardLayout layout) {
    if (!game.inFever) return;
    final card = _cardRRect(layout);
    final t = game.time;
    final glow = 0.55 + 0.25 * math.sin(t * 9) + 0.2 * math.sin(t * 23);
    _stroke
      ..strokeWidth = layout.cell * 0.16
      ..color = const Color(0xFFFF6A1A).withValues(alpha: 0.35 * glow)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, layout.cell * 0.18);
    canvas.drawRRect(card, _stroke);
    _stroke
      ..maskFilter = null
      ..strokeWidth = layout.cell * 0.05
      ..color = const Color(0xFFFFA62B).withValues(alpha: 0.85 * glow);
    canvas.drawRRect(card.deflate(layout.cell * 0.03), _stroke);
  }

  /// The board's border lights up in the colour of a pop, stronger in chains.
  void _paintPulse(Canvas canvas, BoardLayout layout) {
    if (game.boardLight <= 0) return;
    final card = _cardRRect(layout);
    _stroke
      ..strokeWidth = layout.cell * (0.04 + 0.06 * game.boardLight)
      ..color = game.boardLightColor.withValues(alpha: 0.6 * game.boardLight);
    canvas.drawRRect(card.deflate(layout.cell * 0.03), _stroke);
  }

  /// Red tint sliding down from the top of nearly full columns. A full
  /// column flashes hard when the next row is about to rise: that rise would
  /// push its top ball out and end the round.
  void _paintDanger(Canvas canvas, BoardLayout layout, Board board) {
    final cell = layout.cell;
    final rules = game.rules;
    for (var c = 0; c < layout.columns; c++) {
      final height = board.height(c);
      if (height < layout.rows - 2) continue;
      final critical = height >= layout.rows && rules.pressure <= 1 && !rules.isOver;
      final pulse = critical ? 0.55 + 0.45 * math.sin(game.time * 12) : 0.7 + 0.3 * math.sin(game.time * 6);
      final top = layout.lane(c);
      final lane = Rect.fromLTWH(top.left, top.top, top.width, critical ? top.height : cell * 2.7).deflate(cell * 0.06);
      _fill.shader = Gradient.linear(lane.topCenter, lane.bottomCenter, [
        Palette.danger.withValues(alpha: (critical ? 0.6 : 0.45) * pulse),
        Palette.danger.withValues(alpha: critical ? 0.12 * pulse : 0),
      ]);
      canvas.drawRRect(RRect.fromRectAndRadius(lane, Radius.circular(cell * 0.45)), _fill);
    }
    _fill.shader = null;
  }

  /// The rise meter: one segment per drop until the next row rises. Lit
  /// segments are drops left; they turn red for the last two.
  void _paintMeter(Canvas canvas, BoardLayout layout) {
    final rules = game.rules;
    final rect = layout.rect;
    final cell = layout.cell;
    final total = math.max(1, game.config.pressureInterval(rules.level));
    final left = rules.pressure.clamp(0, total);
    final urgent = left <= 2;
    final pulse = left <= 1 ? 0.5 + 0.5 * math.sin(game.time * 8) : 1.0;
    final lit = urgent ? Palette.danger.withValues(alpha: 0.6 + 0.4 * pulse) : Palette.accent;

    final gap = cell * 0.08;
    final x0 = rect.left + cell * 0.12;
    final width = rect.width - cell * 0.24;
    final w = (width - gap * (total - 1)) / total;
    final h = cell * 0.1;
    for (var i = 0; i < total; i++) {
      final seg = Rect.fromLTWH(x0 + i * (w + gap), layout.meterY - h / 2, w, h);
      _fill.color = i < left ? lit : Palette.pipEmpty;
      canvas.drawRRect(RRect.fromRectAndRadius(seg, Radius.circular(h / 2)), _fill);
    }
  }

  /// The next row, already in its shells, bobbing gently in the tray.
  void _paintDockBalls(Canvas canvas, BoardLayout layout, OrbSprites sprites) {
    final rules = game.rules;
    final cell = layout.cell;
    final y = layout.trayCenterY;
    final row = rules.nextRow;
    final lift = rules.pressure <= 1 ? (0.5 + 0.5 * math.sin(game.time * 8)) * cell * 0.03 : 0.0;
    for (var c = 0; c < row.length; c++) {
      final at = Offset(layout.center(c.toDouble(), 0).dx, y);
      final bob = math.sin(game.time * 1.8 + c * 0.9) * cell * 0.02 - lift;
      final orb = VisualOrb(row[c], c.toDouble(), 0)..scale = 0.62;
      paintOrb(canvas, sprites, at.translate(0, bob), orb, time: game.time);
    }
  }

  /// The card: header, board, then the rise meter and the next-row tray.
  RRect _cardRRect(BoardLayout layout) => RRect.fromRectAndRadius(layout.cardRect, Radius.circular(layout.cell * 0.5));

  void _ensureStatic(BoardLayout layout) {
    if (_static != null && _staticFor == (layout.cardRect, layout.wellTop) && _staticDark == Palette.dark) return;
    final card = _cardRRect(layout);
    // Room for the shadow around the card.
    final bounds = card.outerRect.inflate(layout.cell * 0.6);
    final ratio = DevOptions.pixelRatio;

    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(ratio)
      ..translate(-bounds.left, -bounds.top);
    _paintStatic(canvas, layout, card);
    final picture = recorder.endRecording();
    _static?.dispose();
    _static = picture.toImageSync((bounds.width * ratio).ceil(), (bounds.height * ratio).ceil());
    picture.dispose();
    _staticFor = (layout.cardRect, layout.wellTop);
    _staticDark = Palette.dark;
    _staticBounds = bounds;
  }

  void _paintStatic(Canvas canvas, BoardLayout layout, RRect card) {
    final rect = layout.rect;
    final cell = layout.cell;
    final paint = Paint();

    // A soft, close shadow: lifted off the sky, not floating.
    paint
      ..color = Palette.panelShadow
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.18);
    canvas.drawRRect(card.shift(Offset(0, cell * 0.08)), paint);
    paint
      ..maskFilter = null
      ..color = Palette.card;
    canvas.drawRRect(card, paint);
    // Winter: a red panel behind the header row (score and level), inset in the card with
    // rounded corners and gold piping, with faint snowflakes and snow on top.
    RRect? plate;
    if (Season.winter) {
      final inset = cell * 0.13;
      plate = RRect.fromLTRBR(
        card.left + inset,
        card.top + inset,
        card.right - inset,
        layout.headerRect.bottom - cell * 0.02,
        Radius.circular(card.tlRadiusX - inset * 0.6),
      );
      final box = plate.outerRect;
      canvas.drawRRect(plate.shift(Offset(0, cell * 0.05)), Paint()..color = const Color(0x33A01A2C));
      canvas.drawRRect(
          plate,
          Paint()
            ..shader = Gradient.linear(box.topCenter, box.bottomCenter, const [Color(0xFFF0505D), Color(0xFFD3303F)]));
      canvas.save();
      canvas.clipRRect(plate);
      final flake = Paint()
        ..color = const Color(0x33FFFFFF)
        ..strokeWidth = cell * 0.035
        ..strokeCap = StrokeCap.round;
      final random = math.Random(11);
      for (var i = 0; i < 9; i++) {
        final c = Offset(box.left + random.nextDouble() * box.width, box.top + box.height * (0.4 + random.nextDouble() * 0.55));
        final r = cell * (0.07 + random.nextDouble() * 0.07);
        for (var k = 0; k < 3; k++) {
          final a = k * math.pi / 3;
          final d = Offset(math.cos(a), math.sin(a)) * r;
          canvas.drawLine(c - d, c + d, flake);
        }
      }
      canvas.restore();
      canvas.drawRRect(
          plate.deflate(cell * 0.025),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = cell * 0.05
            ..color = const Color(0xFFFFC94A));
    }
    // At night a faint lit rim lifts the card off the sky.
    canvas.drawRRect(
        card.deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Palette.edge);

    // The well the balls sit in, reaching up to the header.
    final well = RRect.fromRectAndRadius(
      Rect.fromLTRB(rect.left - cell * 0.07, layout.wellTop, rect.right + cell * 0.07, rect.bottom + cell * 0.07),
      Radius.circular(cell * 0.42),
    );
    paint.color = Palette.well;
    canvas.drawRRect(well, paint);
    canvas.save();
    canvas.clipRRect(well);
    // Alternate lanes, so columns are easy to tell apart.
    paint.color = Palette.laneAlt;
    for (var c = 1; c < layout.columns; c += 2) {
      final lane = layout.lane(c).deflate(cell * 0.06);
      canvas.drawRRect(RRect.fromRectAndRadius(lane, Radius.circular(cell * 0.42)), paint);
    }
    canvas.restore();
    // Winter: a cap of snow on the card.
    if (plate != null) paintBoardSnow(canvas, plate, cell * 0.5);
  }
}
