import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'characters.dart';

// A player's character, built from scratch: face colour, head shape, ears,
// hair, eyes, brows, mouth, nose, cheeks, a hat, an extra and a backdrop.
// Basic parts are free; the fancy ones are bought once with coins
// (lookPartId). Board pieces keep using [Look] and [CharacterArt].

/// Face (skin) colour. The special ones are gradients.
enum Skin implements LookPart {
  peach('Peach', 0, Color(0xFFFFD2B0)),
  tan('Tan', 0, Color(0xFFE9B489)),
  brown('Brown', 0, Color(0xFFB97B4D)),
  cocoa('Cocoa', 0, Color(0xFF7E4E2E)),
  cream('Cream', 0, Color(0xFFFFF3E0)),
  orange('Orange', 0, Color(0xFFFFAE63)),
  lemon('Lemon', 0, Color(0xFFFFE27A)),
  pink('Pink', 0, Color(0xFFFFB5C9)),
  slime('Slime', 0, Color(0xFF9BE37A)),
  mint('Mint', 0, Color(0xFFA6EDD3)),
  sky('Sky', 0, Color(0xFFA9D6FF)),
  lilac('Lilac', 0, Color(0xFFD3C2FF)),
  stone('Stone', 0, Color(0xFFB4BCCB)),
  night('Night', 0, Color(0xFF4A5578)),
  gold('Gold', 300, Color(0xFFFFCB45)),
  ice('Ice', 350, Color(0xFFBDE8FF)),
  lava('Lava', 400, Color(0xFFFF6A3D)),
  galaxy('Galaxy', 500, Color(0xFF5B3FD9)),
  rainbow('Rainbow', 600, Color(0xFFFF8FB8));

  const Skin(this.label, this.price, this.color);
  @override
  final String label;
  @override
  final int price;
  final Color color;
}

enum HeadShape implements LookPart {
  round('Round', 0),
  tall('Tall', 0),
  wide('Wide', 0),
  square('Square', 0),
  pear('Pear', 0),
  blob('Cloud', 200),
  ghost('Ghost', 300),
  box('Robot', 350);

  const HeadShape(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

enum Ears implements LookPart {
  none('None', 0),
  human('Ears', 0),
  cat('Cat', 0),
  bear('Bear', 0),
  bunny('Bunny', 0),
  mouse('Mouse', 0),
  puppy('Puppy', 0),
  fox('Fox', 0),
  elf('Elf', 0),
  horns('Little horns', 250),
  antennae('Antennae', 250),
  antlers('Antlers', 400),
  dragon('Dragon', 400),
  unicorn('Unicorn', 450),
  wings('Angel wings', 500);

  const Ears(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

enum Hair implements LookPart {
  none('None', 0),
  tuft('Tuft', 0),
  short('Short', 0),
  spiky('Spiky', 0),
  swoop('Swoop', 0),
  bob('Bob', 0),
  curly('Curly', 0),
  buns('Buns', 0),
  pigtails('Pigtails', 0),
  ponytail('Ponytail', 0),
  long('Long', 0),
  mohawk('Mohawk', 200),
  afro('Big puff', 250),
  flame('Flame', 450);

  const Hair(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

enum HairColor implements LookPart {
  brown('Brown', 0, Color(0xFF7A4A2A)),
  black('Black', 0, Color(0xFF2E2838)),
  blonde('Blonde', 0, Color(0xFFFFD45C)),
  ginger('Ginger', 0, Color(0xFFE9762B)),
  white('White', 0, Color(0xFFF4F1FA)),
  pink('Pink', 0, Color(0xFFFF7EB6)),
  blue('Blue', 0, Color(0xFF4AA8FF)),
  purple('Purple', 0, Color(0xFF8E6BFF)),
  green('Green', 0, Color(0xFF3CC77E)),
  rainbow('Rainbow', 400, Color(0xFFFF8FB8)),
  galaxy('Galaxy', 450, Color(0xFF4A2FC0));

  const HairColor(this.label, this.price, this.color);
  @override
  final String label;
  @override
  final int price;
  final Color color;
}

enum EyeStyle implements LookPart {
  dots('Dots', 0),
  big('Shiny', 0),
  happy('Happy', 0),
  wink('Wink', 0),
  sleepy('Sleepy', 0),
  cool('Cool', 0),
  lashes('Lashes', 0),
  wide('Wide', 0),
  anime('Sparkly', 0),
  hearts('Hearts', 200),
  stars('Stars', 250),
  swirl('Dizzy', 300),
  cyclops('One eye', 300),
  laser('Laser', 400);

  const EyeStyle(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

enum Brows implements LookPart {
  none('None', 0),
  soft('Soft', 0),
  thick('Thick', 0),
  angry('Fierce', 0),
  worried('Worried', 0),
  uni('Unibrow', 0);

  const Brows(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

enum Mouth implements LookPart {
  smile('Smile', 0),
  grin('Grin', 0),
  laugh('Laugh', 0),
  tongue('Tongue', 0),
  cat('Cat', 0),
  smirk('Smirk', 0),
  oh('Oh', 0),
  buck('Buck teeth', 0),
  fangs('Fangs', 200),
  braces('Braces', 200),
  gold('Gold tooth', 300);

  const Mouth(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

enum Nose implements LookPart {
  none('None', 0),
  dot('Dot', 0),
  button('Button', 0),
  round('Round', 0),
  cat('Cat', 0),
  snout('Snout', 0),
  beak('Beak', 0),
  clown('Clown', 200);

  const Nose(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

enum Cheeks implements LookPart {
  none('None', 0),
  blush('Blush', 0),
  freckles('Freckles', 0),
  whiskers('Whiskers', 0),
  stripes('Stripes', 0),
  spots('Spots', 0),
  bandaid('Plaster', 0),
  heart('Heart', 150),
  star('Star', 150),
  bolt('Lightning', 250),
  gems('Gems', 350);

  const Cheeks(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

/// A built character. Saved (and sent to the leaderboard) as "@" and one
/// letter per part, e.g. "@0a3200...": 14 letters.
@immutable
class AvatarLook {
  const AvatarLook({
    this.skin = Skin.peach,
    this.head = HeadShape.round,
    this.ears = Ears.none,
    this.hair = Hair.short,
    this.hairColor = HairColor.brown,
    this.eyes = EyeStyle.dots,
    this.brows = Brows.none,
    this.mouth = Mouth.smile,
    this.nose = Nose.none,
    this.cheeks = Cheeks.blush,
    this.hat = Hat.none,
    this.extra = Extra.none,
    this.backdrop = Backdrop.soft,
  });

  final Skin skin;
  final HeadShape head;
  final Ears ears;
  final Hair hair;
  final HairColor hairColor;
  final EyeStyle eyes;
  final Brows brows;
  final Mouth mouth;
  final Nose nose;
  final Cheeks cheeks;
  final Hat hat;
  final Extra extra;
  final Backdrop backdrop;

  /// Every part's options, in saving order.
  static const slots = <List<LookPart>>[
    Skin.values,
    HeadShape.values,
    Ears.values,
    Hair.values,
    HairColor.values,
    EyeStyle.values,
    Brows.values,
    Mouth.values,
    Nose.values,
    Cheeks.values,
    Hat.values,
    Extra.values,
    Backdrop.values,
  ];

  List<LookPart> get parts => [skin, head, ears, hair, hairColor, eyes, brows, mouth, nose, cheeks, hat, extra, backdrop];

  static const _digits = '0123456789abcdefghijklmnopqrstuvwxyz';

  String encode() => '@${parts.map((p) => _digits[(p as Enum).index]).join()}';

  static AvatarLook _fromParts(List<LookPart> p) => AvatarLook(
        skin: p[0] as Skin,
        head: p[1] as HeadShape,
        ears: p[2] as Ears,
        hair: p[3] as Hair,
        hairColor: p[4] as HairColor,
        eyes: p[5] as EyeStyle,
        brows: p[6] as Brows,
        mouth: p[7] as Mouth,
        nose: p[8] as Nose,
        cheeks: p[9] as Cheeks,
        hat: p[10] as Hat,
        extra: p[11] as Extra,
        backdrop: p[12] as Backdrop,
      );

  /// Reads a saved character. Older saves (an animal like "fox:3a102") turn
  /// into a built look of that animal.
  static AvatarLook parse(String? text) {
    final s = text ?? '';
    if (!s.startsWith('@')) return _fromAnimal(Look.parse(s));
    final code = s.substring(1);
    return _fromParts([
      for (final (i, values) in slots.indexed)
        () {
          final n = i < code.length ? _digits.indexOf(code[i]) : 0;
          return n >= 0 && n < values.length ? values[n] : values.first;
        }(),
    ]);
  }

  /// Swaps one part.
  AvatarLook withPart(LookPart part) {
    final p = parts;
    final i = slots.indexWhere((values) => values.contains(part));
    if (i < 0) return this;
    p[i] = part;
    return _fromParts(p);
  }

  /// The parts that cost coins.
  List<LookPart> get paidParts => parts.where((p) => p.price > 0).toList();

  /// A random look from the parts [canUse] allows.
  static AvatarLook random(math.Random r, {bool Function(LookPart)? canUse}) {
    final ok = canUse ?? (_) => true;
    return _fromParts([
      for (final values in slots)
        () {
          final options = values.where(ok).toList();
          return options[r.nextInt(options.length)];
        }(),
    ]);
  }

  /// The old animal characters as built looks.
  static AvatarLook _fromAnimal(Look old) {
    final base = switch (old.character) {
      Character.cat => const AvatarLook(skin: Skin.orange, ears: Ears.cat, hair: Hair.none, eyes: EyeStyle.happy, mouth: Mouth.cat, nose: Nose.cat, cheeks: Cheeks.whiskers),
      Character.dog => const AvatarLook(skin: Skin.tan, ears: Ears.puppy, hair: Hair.none, mouth: Mouth.tongue, nose: Nose.round),
      Character.bunny => const AvatarLook(skin: Skin.cream, ears: Ears.bunny, hair: Hair.none, mouth: Mouth.buck, nose: Nose.button),
      Character.bear => const AvatarLook(skin: Skin.brown, ears: Ears.bear, hair: Hair.none, eyes: EyeStyle.happy, nose: Nose.round),
      Character.frog => const AvatarLook(skin: Skin.slime, head: HeadShape.wide, hair: Hair.none, eyes: EyeStyle.big, mouth: Mouth.grin),
      Character.chick => const AvatarLook(skin: Skin.lemon, hair: Hair.tuft, hairColor: HairColor.ginger, eyes: EyeStyle.happy, nose: Nose.beak),
      Character.panda => const AvatarLook(skin: Skin.cream, ears: Ears.bear, hair: Hair.none, nose: Nose.round),
      Character.pig => const AvatarLook(skin: Skin.pink, ears: Ears.bear, hair: Hair.none, eyes: EyeStyle.happy, nose: Nose.snout),
      Character.fox => const AvatarLook(skin: Skin.orange, ears: Ears.fox, hair: Hair.none, eyes: EyeStyle.happy, mouth: Mouth.cat, nose: Nose.dot, cheeks: Cheeks.whiskers),
      Character.penguin => const AvatarLook(skin: Skin.night, hair: Hair.none, eyes: EyeStyle.big, nose: Nose.beak),
      Character.koala => const AvatarLook(skin: Skin.stone, ears: Ears.mouse, hair: Hair.none, nose: Nose.round),
      Character.owl => const AvatarLook(skin: Skin.brown, ears: Ears.cat, hair: Hair.none, eyes: EyeStyle.wide, nose: Nose.beak),
      Character.ghost => const AvatarLook(skin: Skin.cream, head: HeadShape.tall, hair: Hair.none, eyes: EyeStyle.big, mouth: Mouth.oh),
      Character.alien => const AvatarLook(skin: Skin.slime, ears: Ears.elf, hair: Hair.none, eyes: EyeStyle.anime),
      Character.robot => const AvatarLook(skin: Skin.stone, head: HeadShape.square, hair: Hair.none, eyes: EyeStyle.cool, mouth: Mouth.grin),
      Character.dino => const AvatarLook(skin: Skin.mint, hair: Hair.spiky, hairColor: HairColor.green, mouth: Mouth.grin),
      Character.dragon => const AvatarLook(skin: Skin.pink, ears: Ears.elf, hair: Hair.spiky, hairColor: HairColor.ginger, mouth: Mouth.grin),
      Character.unicorn => const AvatarLook(skin: Skin.cream, ears: Ears.cat, hair: Hair.long, hairColor: HairColor.pink, eyes: EyeStyle.lashes),
    };
    return base.withPart(old.hat).withPart(old.extra).withPart(old.backdrop);
  }

  @override
  bool operator ==(Object other) => other is AvatarLook && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}

const _ink = Color(0xFF2B2340);
const _pink = Color(0xFFFFA3C2);

/// The head's outline and size.
class _Geo {
  _Geo(this.c, this.r, this.shape) {
    final cx = c.dx, cy = c.dy;
    switch (shape) {
      case HeadShape.round:
        rx = r;
        ry = r;
        path = Path()..addOval(Rect.fromCircle(center: c, radius: r));
      case HeadShape.tall:
        rx = r * 0.86;
        ry = r * 1.06;
        path = Path()..addOval(Rect.fromCenter(center: c, width: rx * 2, height: ry * 2));
      case HeadShape.wide:
        rx = r * 1.12;
        ry = r * 0.9;
        path = Path()..addOval(Rect.fromCenter(center: c, width: rx * 2, height: ry * 2));
      case HeadShape.square:
        rx = r * 0.98;
        ry = r * 0.96;
        path = Path()
          ..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: rx * 2, height: ry * 2), Radius.circular(r * 0.45)));
      case HeadShape.box:
        rx = r * 0.95;
        ry = r * 0.92;
        path = Path()
          ..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: rx * 2, height: ry * 2), Radius.circular(r * 0.2)));
      case HeadShape.pear:
        rx = r;
        ry = r;
        final top = cy - r;
        path = Path()
          ..moveTo(cx, top)
          ..cubicTo(cx + r * 0.7, top, cx + r * 1.02, cy + r * 0.1, cx + r, cy + r * 0.45)
          ..cubicTo(cx + r * 0.98, cy + r * 0.9, cx + r * 0.55, cy + r, cx, cy + r)
          ..cubicTo(cx - r * 0.55, cy + r, cx - r * 0.98, cy + r * 0.9, cx - r, cy + r * 0.45)
          ..cubicTo(cx - r * 1.02, cy + r * 0.1, cx - r * 0.7, top, cx, top)
          ..close();
      case HeadShape.blob:
        rx = r * 1.04;
        ry = r * 1.04;
        var p = Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.82));
        for (var i = 0; i < 7; i++) {
          final a = -math.pi / 2 + i * math.pi * 2 / 7;
          p = Path.combine(PathOperation.union, p,
              Path()..addOval(Rect.fromCircle(center: c + Offset(math.cos(a), math.sin(a)) * r * 0.66, radius: r * 0.38)));
        }
        path = p;
      case HeadShape.ghost:
        rx = r;
        ry = r;
        final p = Path()
          ..moveTo(cx - r, cy + r * 0.95)
          ..lineTo(cx - r, cy)
          ..arcToPoint(Offset(cx + r, cy), radius: Radius.circular(r))
          ..lineTo(cx + r, cy + r * 0.95);
        for (var i = 0; i < 4; i++) {
          final x0 = cx + r - i * r / 2;
          p.quadraticBezierTo(x0 - r / 8, cy + r * 1.22, x0 - r / 4, cy + r * 0.95);
          p.quadraticBezierTo(x0 - r * 3 / 8, cy + r * 0.7, x0 - r / 2, cy + r * 0.95);
        }
        path = p..close();
    }
  }

  final Offset c;
  final double r;
  final HeadShape shape;
  late final double rx;
  late final double ry;
  late final Path path;

  double get top => c.dy - ry;
  double get bottom => c.dy + ry;
  double get left => c.dx - rx;
  double get right => c.dx + rx;
  Rect get bounds => Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
}

/// Draws [AvatarLook]s.
abstract final class AvatarArt {
  static Color skinColor(AvatarLook l) => l.skin.color;

  static Paint skinPaint(AvatarLook l, Rect rect) {
    final paint = Paint()..color = l.skin.color;
    final r = rect.inflate(rect.width * 0.2);
    switch (l.skin) {
      case Skin.gold:
        paint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF0A8), Color(0xFFFFC93C), Color(0xFFE09A00)],
        ).createShader(r);
      case Skin.ice:
        paint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFBDE8FF), Color(0xFF7FC8F5)],
        ).createShader(r);
      case Skin.lava:
        paint.shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFC93C), Color(0xFFFF6A1A), Color(0xFFD6243F)],
        ).createShader(r);
      case Skin.galaxy:
        paint.shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFF9B7BFF), Color(0xFF5B3FD9), Color(0xFF2A1A6E)],
        ).createShader(r);
      case Skin.rainbow:
        paint.shader = const SweepGradient(colors: [
          Color(0xFFFF8FB8),
          Color(0xFFFFC94D),
          Color(0xFF8BE38A),
          Color(0xFF7FC8FF),
          Color(0xFFB59CFF),
          Color(0xFFFF8FB8),
        ]).createShader(r);
      case _:
        break;
    }
    return paint;
  }

  static Paint hairPaint(AvatarLook l, Rect rect) {
    final paint = Paint()..color = l.hairColor.color;
    if (l.hair == Hair.flame) {
      paint.shader = const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [Color(0xFFFF3D3D), Color(0xFFFF8A1A), Color(0xFFFFE066)],
      ).createShader(rect);
      return paint;
    }
    switch (l.hairColor) {
      case HairColor.rainbow:
        paint.shader = const LinearGradient(colors: [
          Color(0xFFFF6B7A),
          Color(0xFFFFB347),
          Color(0xFFFFE066),
          Color(0xFF7ED957),
          Color(0xFF5AB8FF),
          Color(0xFFB08CFF),
        ]).createShader(rect);
      case HairColor.galaxy:
        paint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB04CFF), Color(0xFF4A2FC0), Color(0xFF160E3A)],
        ).createShader(rect);
      case _:
        break;
    }
    return paint;
  }

  static Color _dark(Color c, [double k = 0.3]) => Color.lerp(c, Colors.black, k)!;

  static Paint _stroke(double w, Color c) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = w
    ..color = c;

  static Path _tri(Offset a, Offset b, Offset c) => Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(c.dx, c.dy)
    ..close();

  /// How far big hair sticks up above the head (hats sit on it).
  static double _hairLift(Hair h, double r) => switch (h) {
        Hair.afro => r * 0.42,
        Hair.spiky || Hair.mohawk || Hair.flame => r * 0.22,
        Hair.curly || Hair.buns || Hair.tuft => r * 0.1,
        _ => r * 0.03,
      };

  /// The whole character filling the square [size], in its round backdrop.
  static void paint(Canvas canvas, Size size, AvatarLook l, {Expression expression = Expression.happy, bool backdrop = true}) {
    final s = size.width;
    final full = Offset(s / 2, s / 2);
    if (backdrop) {
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: full, radius: s / 2)));
      CharacterArt.drawBackdrop(canvas, Offset.zero & size, l.backdrop, Color.lerp(skinColor(l), Colors.white, 0.72)!);
    }
    final tall = {Hat.wizard, Hat.party, Hat.topHat, Hat.crown, Hat.chef}.contains(l.hat) ||
        l.hair == Hair.afro ||
        {Ears.bunny, Ears.antlers, Ears.unicorn, Ears.antennae}.contains(l.ears);
    final r = s * (tall ? 0.255 : 0.285);
    final c = Offset(s / 2, s * (tall ? 0.6 : 0.56));
    drawHead(canvas, c, r, l, expression: expression);
    if (backdrop) canvas.restore();
  }

  /// The character's head of about radius [r] at [c].
  static void drawHead(Canvas canvas, Offset c, double r, AvatarLook l, {Expression expression = Expression.happy}) {
    final g = _Geo(c, r, l.head);
    _hairBack(canvas, g, l);
    _earsBehind(canvas, g, l);
    // The head, shaded so it looks round.
    canvas.drawPath(g.path, skinPaint(l, g.bounds));
    canvas.save();
    canvas.clipPath(g.path);
    final b = g.bounds;
    canvas.drawRect(
        b.inflate(r),
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.55),
            radius: 0.75,
            colors: [Colors.white.withValues(alpha: 0.38), Colors.white.withValues(alpha: 0)],
          ).createShader(b));
    canvas.drawRect(
        b.inflate(r),
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.05, -0.25),
            radius: 0.95,
            colors: [Colors.transparent, Colors.transparent, Colors.black.withValues(alpha: 0.16)],
            stops: const [0, 0.72, 1],
          ).createShader(b));
    _cheeks(canvas, g, l);
    canvas.restore();
    canvas.drawPath(g.path, _stroke(r * 0.04, _dark(skinColor(l), 0.45).withValues(alpha: 0.3)));
    if (l.head == HeadShape.box) {
      // Bolts on the sides.
      for (final side in [-1.0, 1.0]) {
        final at = Offset(c.dx + side * (g.rx + r * 0.06), c.dy);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: r * 0.16, height: r * 0.42), Radius.circular(r * 0.06)),
            Paint()..color = const Color(0xFF8A96AE));
      }
    }

    final ex = l.head == HeadShape.wide ? g.rx * 0.42 : g.rx * 0.4;
    final ey = c.dy - g.ry * 0.04;
    _eyes(canvas, g, l, expression, ex, ey);
    _brows(canvas, g, l, expression, ex, ey);
    _nose(canvas, g, l);
    _mouth(canvas, g, l, expression);
    _hairFront(canvas, g, l);
    _earsFront(canvas, g, l);
    // Extras: neck things sit under the chin.
    final neck = Offset(c.dx, g.bottom - g.rx * 0.95);
    CharacterArt.drawExtra(canvas, neck, g.rx, l.extra, ex, ey - neck.dy);
    final hr = math.max(g.rx, r * 0.95);
    final top = g.top - _hairLift(l.hair, r);
    CharacterArt.drawHat(canvas, Offset(c.dx, top + hr * 0.86), hr, l.hat);
  }

  // --- Ears --------------------------------------------------------------

  static void _earsBehind(Canvas canvas, _Geo g, AvatarLook l) {
    final c = g.c, r = g.r, rx = g.rx, top = g.top;
    final fill = skinPaint(l, g.bounds);
    final inner = Paint()..color = _pink;
    final dark = Paint()..color = _dark(skinColor(l));
    switch (l.ears) {
      case Ears.none || Ears.puppy:
        break;
      case Ears.human:
        for (final side in [-1.0, 1.0]) {
          final at = Offset(c.dx + side * rx * 0.97, c.dy + r * 0.04);
          canvas.drawOval(Rect.fromCenter(center: at, width: r * 0.32, height: r * 0.44), fill);
          canvas.drawOval(Rect.fromCenter(center: at + Offset(side * r * 0.03, 0), width: r * 0.16, height: r * 0.26),
              Paint()..color = _dark(skinColor(l), 0.15));
        }
      case Ears.cat || Ears.fox || Ears.unicorn:
        final tall = l.ears == Ears.fox ? 0.62 : (l.ears == Ears.unicorn ? 0.32 : 0.42);
        for (final side in [-1.0, 1.0]) {
          final a = Offset(c.dx + side * rx * 0.2, top + r * 0.2);
          final tip = Offset(c.dx + side * rx * 0.8, top - r * tall);
          final b = Offset(c.dx + side * rx * 0.98, top + r * 0.6);
          final ear = _tri(a, tip, b);
          canvas.drawPath(ear, fill);
          canvas.drawPath(ear, _stroke(r * 0.08, fill.color)..shader = fill.shader);
          final mid = Offset.lerp(a, b, 0.5)!;
          final innerEar = _tri(Offset.lerp(a, mid, 0.45)!, Offset.lerp(tip, mid, 0.22)!, Offset.lerp(b, mid, 0.45)!);
          canvas.drawPath(innerEar, l.ears == Ears.fox ? (Paint()..color = const Color(0xFF3A2A2A)) : inner);
        }
      case Ears.bear:
        for (final side in [-1.0, 1.0]) {
          final at = Offset(c.dx + side * rx * 0.74, top + r * 0.18);
          canvas.drawCircle(at, r * 0.34, fill);
          canvas.drawCircle(at, r * 0.18, Paint()..color = _dark(skinColor(l), 0.18));
        }
      case Ears.mouse:
        for (final side in [-1.0, 1.0]) {
          final at = Offset(c.dx + side * rx * 0.86, top + r * 0.12);
          canvas.drawCircle(at, r * 0.47, fill);
          canvas.drawCircle(at, r * 0.29, inner);
        }
      case Ears.bunny:
        for (final side in [-1.0, 1.0]) {
          final base = Offset(c.dx + side * rx * 0.42, top + r * 0.3);
          canvas.save();
          canvas.translate(base.dx, base.dy);
          canvas.rotate(side * 0.2);
          canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.7), width: r * 0.5, height: r * 1.45), fill);
          canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.68), width: r * 0.25, height: r * 1.05), inner);
          canvas.restore();
        }
      case Ears.elf:
        for (final side in [-1.0, 1.0]) {
          final ear = _tri(Offset(c.dx + side * rx * 0.85, c.dy - r * 0.28), Offset(c.dx + side * rx * 1.5, c.dy - r * 0.62),
              Offset(c.dx + side * rx * 0.9, c.dy + r * 0.2));
          canvas.drawPath(ear, fill);
          canvas.drawPath(ear, _stroke(r * 0.06, fill.color)..shader = fill.shader);
          canvas.drawPath(
              _tri(Offset(c.dx + side * rx * 0.98, c.dy - r * 0.18), Offset(c.dx + side * rx * 1.36, c.dy - r * 0.5),
                  Offset(c.dx + side * rx * 0.98, c.dy + r * 0.06)),
              Paint()..color = _dark(skinColor(l), 0.15));
        }
      case Ears.horns:
        for (final side in [-1.0, 1.0]) {
          final horn = Path()
            ..moveTo(c.dx + side * rx * 0.28, top + r * 0.16)
            ..quadraticBezierTo(c.dx + side * rx * 0.36, top - r * 0.3, c.dx + side * rx * 0.68, top - r * 0.42)
            ..quadraticBezierTo(c.dx + side * rx * 0.56, top - r * 0.08, c.dx + side * rx * 0.66, top + r * 0.28)
            ..close();
          canvas.drawPath(
              horn,
              Paint()
                ..shader = const LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xFFD6243F), Color(0xFFFF6A7A)],
                ).createShader(horn.getBounds()));
        }
      case Ears.antennae:
        for (final side in [-1.0, 1.0]) {
          final tip = Offset(c.dx + side * rx * 0.6, top - r * 0.62);
          canvas.drawLine(Offset(c.dx + side * rx * 0.28, top + r * 0.2), tip, _stroke(r * 0.08, dark.color));
          canvas.drawCircle(tip, r * 0.15, Paint()..color = const Color(0xFFFF6FD8));
          canvas.drawCircle(tip + Offset(-r * 0.05, -r * 0.05), r * 0.05, Paint()..color = Colors.white);
        }
      case Ears.antlers:
        final p = _stroke(r * 0.11, const Color(0xFF9A6A3C));
        for (final side in [-1.0, 1.0]) {
          final base = Offset(c.dx + side * rx * 0.36, top + r * 0.12);
          final tip = Offset(c.dx + side * rx * 0.86, top - r * 0.78);
          final mid = Offset.lerp(base, tip, 0.45)!;
          canvas.drawLine(base, tip, p);
          canvas.drawLine(mid, mid + Offset(-side * r * 0.28, -r * 0.36), p);
          canvas.drawLine(Offset.lerp(base, tip, 0.75)!, Offset.lerp(base, tip, 0.75)! + Offset(side * r * 0.36, -r * 0.12), p);
        }
      case Ears.dragon:
        final horn = Paint()..color = const Color(0xFFFFD27A);
        for (final side in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(c.dx + side * rx * 0.3, top + r * 0.2)
              ..quadraticBezierTo(c.dx + side * rx * 0.5, top - r * 0.4, c.dx + side * rx * 0.85, top - r * 0.45)
              ..quadraticBezierTo(c.dx + side * rx * 0.65, top - r * 0.05, c.dx + side * rx * 0.68, top + r * 0.38)
              ..close(),
            horn,
          );
          canvas.drawPath(
            _tri(Offset(c.dx + side * rx * 0.85, c.dy - r * 0.3), Offset(c.dx + side * rx * 1.38, c.dy - r * 0.75),
                Offset(c.dx + side * rx, c.dy + r * 0.1)),
            dark,
          );
        }
      case Ears.wings:
        for (final side in [-1.0, 1.0]) {
          for (var i = 0; i < 3; i++) {
            canvas.save();
            canvas.translate(c.dx + side * (rx * 1.05 + r * 0.12 * i), c.dy - r * (0.05 + 0.12 * i));
            canvas.rotate(side * (0.9 + i * 0.25));
            canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.28), width: r * 0.32, height: r * (0.75 - i * 0.12)),
                Paint()..color = Color.lerp(Colors.white, const Color(0xFFE6E9FF), i / 3)!);
            canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.28), width: r * 0.32, height: r * (0.75 - i * 0.12)),
                _stroke(r * 0.025, const Color(0x33000000)));
            canvas.restore();
          }
        }
    }
  }

  static void _earsFront(Canvas canvas, _Geo g, AvatarLook l) {
    final c = g.c, r = g.r, rx = g.rx, top = g.top;
    switch (l.ears) {
      case Ears.puppy:
        final dark = Paint()..color = _dark(skinColor(l), 0.32);
        for (final side in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(c.dx + side * rx * 0.86, c.dy - g.ry * 0.5);
          canvas.rotate(side * 0.35);
          canvas.drawOval(Rect.fromCenter(center: Offset(0, r * 0.32), width: r * 0.5, height: r * 0.98), dark);
          canvas.restore();
        }
      case Ears.unicorn:
        final lift = _hairLift(l.hair, r);
        final horn = Path()
          ..moveTo(c.dx - r * 0.16, top - lift + r * 0.12)
          ..lineTo(c.dx, top - lift - r * 0.62)
          ..lineTo(c.dx + r * 0.16, top - lift + r * 0.12)
          ..close();
        canvas.drawPath(
            horn,
            Paint()
              ..shader = const LinearGradient(colors: [Color(0xFFFFE27A), Color(0xFFF2A900)]).createShader(horn.getBounds()));
        final stripe = _stroke(r * 0.04, const Color(0xFFFFF6C8));
        for (final t in [0.3, 0.55, 0.78]) {
          final y = top - lift + r * 0.12 - r * 0.74 * t;
          final half = r * 0.16 * (1 - t);
          canvas.drawLine(Offset(c.dx - half, y + r * 0.04), Offset(c.dx + half, y - r * 0.04), stripe);
        }
      case _:
        break;
    }
  }

  // --- Hair --------------------------------------------------------------

  static void _hairBack(Canvas canvas, _Geo g, AvatarLook l) {
    final c = g.c, r = g.r, top = g.top;
    final area = g.bounds.inflate(r * 0.6);
    final paint = hairPaint(l, area);
    switch (l.hair) {
      case Hair.bob:
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTRB(g.left - r * 0.12, top - r * 0.06, g.right + r * 0.12, c.dy + r * 0.6),
                Radius.circular(r * 0.55)),
            paint);
      case Hair.long:
        final p = Path()
          ..addRRect(RRect.fromRectAndCorners(Rect.fromLTRB(g.left - r * 0.14, top - r * 0.05, g.right + r * 0.14, c.dy + r * 1.25),
              topLeft: Radius.circular(r), topRight: Radius.circular(r), bottomLeft: Radius.circular(r * 0.3), bottomRight: Radius.circular(r * 0.3)));
        canvas.drawPath(p, paint);
      case Hair.pigtails:
        for (final side in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(c.dx + side * (g.rx + r * 0.12), c.dy - r * 0.1);
          canvas.rotate(side * -0.45);
          canvas.drawOval(Rect.fromCenter(center: Offset(0, r * 0.45), width: r * 0.46, height: r * 0.95), paint);
          canvas.restore();
          canvas.drawCircle(Offset(c.dx + side * (g.rx + r * 0.02), c.dy - r * 0.18), r * 0.1, Paint()..color = const Color(0xFFFF5C8A));
        }
      case Hair.ponytail:
        canvas.save();
        canvas.translate(g.right + r * 0.05, c.dy - r * 0.5);
        canvas.rotate(-0.6);
        canvas.drawOval(Rect.fromCenter(center: Offset(r * 0.12, r * 0.5), width: r * 0.5, height: r * 1.1), paint);
        canvas.restore();
      case Hair.buns:
        for (final side in [-1.0, 1.0]) {
          final at = Offset(c.dx + side * g.rx * 0.66, top + r * 0.04);
          canvas.drawCircle(at, r * 0.34, paint);
          canvas.drawCircle(at, r * 0.34, _stroke(r * 0.03, Colors.black.withValues(alpha: 0.12)));
        }
      case Hair.afro:
        final at = Offset(c.dx, c.dy - r * 0.22);
        var p = Path()..addOval(Rect.fromCircle(center: at, radius: r * 1.18));
        for (var i = 0; i < 14; i++) {
          final a = i * math.pi * 2 / 14;
          p = Path.combine(PathOperation.union, p,
              Path()..addOval(Rect.fromCircle(center: at + Offset(math.cos(a), math.sin(a)) * r * 1.12, radius: r * 0.3)));
        }
        canvas.drawPath(p, paint);
      case Hair.curly:
        for (var i = 0; i <= 8; i++) {
          final a = math.pi + i * math.pi / 8;
          canvas.drawCircle(c + Offset(math.cos(a) * g.rx * 1.0, math.sin(a) * g.ry * 0.98 + r * 0.1), r * 0.27, paint);
        }
      case _:
        break;
    }
  }

  static void _hairFront(Canvas canvas, _Geo g, AvatarLook l) {
    if (l.hair == Hair.none) return;
    final c = g.c, r = g.r, top = g.top, cx = c.dx, cy = c.dy;
    final area = g.bounds.inflate(r * 0.6);
    final paint = hairPaint(l, area);
    final shine = _stroke(r * 0.06, Colors.white.withValues(alpha: 0.35));
    final edge = _stroke(r * 0.03, Colors.black.withValues(alpha: 0.12));
    // The head grown a little, for caps of hair to follow its shape.
    const k = 1.08;
    final grown = g.path.transform(Float64List.fromList([
      k, 0, 0, 0, //
      0, k, 0, 0,
      0, 0, 1, 0,
      cx - k * cx, cy - r * 0.03 - k * cy, 0, 1,
    ]));

    void cap(List<Offset> fringe) {
      // Everything above the fringe line (given right to left).
      final region = Path()
        ..moveTo(g.left - r, top - r * 2)
        ..lineTo(g.right + r, top - r * 2);
      for (final p in fringe) {
        region.lineTo(p.dx, p.dy);
      }
      region.close();
      final hair = Path.combine(PathOperation.intersect, grown, region);
      canvas.drawPath(hair, paint);
      canvas.drawPath(hair, edge);
      canvas.save();
      canvas.clipPath(hair);
      canvas.drawArc(Rect.fromCenter(center: Offset(cx, cy), width: g.rx * 1.5, height: g.ry * 1.6), math.pi * 1.18, math.pi * 0.3, false, shine);
      canvas.restore();
    }

    // A fringe line from right to left at height [y], with [bumps] waves.
    List<Offset> wavy(double y, int bumps, double depth) => [
          Offset(g.right + r, y),
          for (var i = 0; i <= bumps * 2; i++)
            Offset(g.right - (g.rx * 2) * i / (bumps * 2), y + (i.isOdd ? depth : 0)),
          Offset(g.left - r, y),
        ];

    final fringeY = cy - g.ry * 0.42;
    switch (l.hair) {
      case Hair.none:
        return;
      case Hair.tuft:
        for (final (dx, a, h) in [(-0.12, -0.5, 0.36), (0.0, 0.0, 0.48), (0.12, 0.5, 0.36)]) {
          canvas.save();
          canvas.translate(cx + dx * r, top + r * 0.12);
          canvas.rotate(a);
          final leaf = Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(-r * 0.14, -r * h * 0.6, 0, -r * h)
            ..quadraticBezierTo(r * 0.14, -r * h * 0.6, 0, 0);
          canvas.drawPath(leaf, paint);
          canvas.restore();
        }
      case Hair.short || Hair.pigtails || Hair.buns:
        cap(wavy(fringeY, 3, r * 0.12));
      case Hair.ponytail:
        cap([
          Offset(g.right + r, cy - g.ry * 0.2),
          Offset(g.right - g.rx * 0.2, cy - g.ry * 0.25),
          Offset(cx + g.rx * 0.1, fringeY - r * 0.05),
          Offset(g.left, cy - g.ry * 0.5),
          Offset(g.left - r, cy - g.ry * 0.5),
        ]);
      case Hair.swoop:
        final swoop = Path();
        cap([
          Offset(g.right + r, cy - g.ry * 0.1),
          Offset(g.right - g.rx * 0.1, cy - g.ry * 0.12),
          Offset(cx + g.rx * 0.3, cy - g.ry * 0.3),
          Offset(cx - g.rx * 0.3, cy - g.ry * 0.55),
          Offset(g.left - r, cy - g.ry * 0.6),
        ]);
        swoop.moveTo(cx - g.rx * 0.5, top + r * 0.06);
        swoop.quadraticBezierTo(cx + g.rx * 0.2, top - r * 0.3, cx + g.rx * 0.75, top + r * 0.1);
        swoop.quadraticBezierTo(cx + g.rx * 0.2, top - r * 0.06, cx - g.rx * 0.5, top + r * 0.06);
        canvas.drawPath(swoop, paint);
      case Hair.bob:
        cap([
          Offset(g.right + r, cy + r * 0.55),
          Offset(g.right - g.rx * 0.18, cy + r * 0.55),
          Offset(g.right - g.rx * 0.22, fringeY + r * 0.04),
          Offset(g.left + g.rx * 0.22, fringeY + r * 0.04),
          Offset(g.left + g.rx * 0.18, cy + r * 0.55),
          Offset(g.left - r, cy + r * 0.55),
        ]);
      case Hair.long:
        cap([
          Offset(g.right + r, cy + r * 0.7),
          Offset(g.right - g.rx * 0.16, cy + r * 0.7),
          Offset(g.right - g.rx * 0.26, cy - g.ry * 0.3),
          Offset(cx + r * 0.04, top + r * 0.18),
          Offset(g.left + g.rx * 0.26, cy - g.ry * 0.3),
          Offset(g.left + g.rx * 0.16, cy + r * 0.7),
          Offset(g.left - r, cy + r * 0.7),
        ]);
      case Hair.spiky || Hair.flame:
        cap(wavy(fringeY, 4, r * 0.16));
        final spikes = Path();
        const n = 5;
        for (var i = 0; i < n; i++) {
          final x = cx - g.rx * 0.8 + g.rx * 1.6 * i / (n - 1);
          final y = top + r * 0.18 + (i - 2).abs() * r * 0.06;
          final h = l.hair == Hair.flame ? r * (0.5 - (i - 2).abs() * 0.08) : r * 0.34;
          spikes.addPath(_tri(Offset(x - r * 0.2, y + r * 0.08), Offset(x + r * 0.04 * (i - 2), y - h), Offset(x + r * 0.2, y + r * 0.08)), Offset.zero);
        }
        canvas.drawPath(spikes, paint);
      case Hair.mohawk:
        canvas.drawPath(
          Path()
            ..moveTo(cx - r * 0.2, top + r * 0.4)
            ..lineTo(cx - r * 0.24, top - r * 0.15)
            ..lineTo(cx - r * 0.08, top - r * 0.02)
            ..lineTo(cx, top - r * 0.36)
            ..lineTo(cx + r * 0.08, top - r * 0.02)
            ..lineTo(cx + r * 0.24, top - r * 0.15)
            ..lineTo(cx + r * 0.2, top + r * 0.4)
            ..close(),
          paint,
        );
      case Hair.curly || Hair.afro:
        final y = fringeY - r * (l.hair == Hair.afro ? 0.06 : 0.02);
        cap(wavy(y - r * 0.05, 3, r * 0.08));
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(Offset(cx - g.rx * 0.7 + g.rx * 1.4 * i / 4, y + (i.isEven ? r * 0.02 : -r * 0.04)), r * 0.2, paint);
        }
    }
  }

  // --- Face --------------------------------------------------------------

  static void _cheeks(Canvas canvas, _Geo g, AvatarLook l) {
    final c = g.c, r = g.r;
    final cheekY = c.dy + g.ry * 0.2;
    final cheekX = g.rx * 0.6;
    switch (l.cheeks) {
      case Cheeks.none:
        break;
      case Cheeks.blush:
        for (final side in [-1.0, 1.0]) {
          canvas.drawOval(Rect.fromCenter(center: Offset(c.dx + side * cheekX, cheekY), width: r * 0.32, height: r * 0.19),
              Paint()..color = const Color(0x66FF6F91));
        }
      case Cheeks.freckles:
        final dot = Paint()..color = const Color(0x99A0522D);
        for (final side in [-1.0, 1.0]) {
          for (final (dx, dy) in const [(0.5, 0.1), (0.62, 0.16), (0.55, 0.24), (0.7, 0.08)]) {
            canvas.drawCircle(Offset(c.dx + side * g.rx * dx, c.dy + r * dy), r * 0.03, dot);
          }
        }
      case Cheeks.whiskers:
        final w = _stroke(r * 0.035, _ink.withValues(alpha: 0.5));
        for (final side in [-1.0, 1.0]) {
          for (final dy in [0.18, 0.32]) {
            canvas.drawLine(Offset(c.dx + side * g.rx * 0.55, c.dy + r * dy), Offset(c.dx + side * g.rx * 1.02, c.dy + r * (dy - 0.06)), w);
          }
        }
      case Cheeks.stripes:
        final stripe = Paint()..color = _dark(skinColor(l), 0.45).withValues(alpha: 0.75);
        for (final side in [-1.0, 1.0]) {
          for (final (dy, len) in const [(-0.3, 0.42), (0.0, 0.5), (0.3, 0.38)]) {
            final y = c.dy + r * dy;
            canvas.drawPath(
                _tri(Offset(c.dx + side * g.rx * 1.05, y - r * 0.08), Offset(c.dx + side * g.rx * (1.05 - len), y),
                    Offset(c.dx + side * g.rx * 1.05, y + r * 0.08)),
                stripe);
          }
        }
        canvas.drawPath(
            _tri(Offset(c.dx - r * 0.12, g.top), Offset(c.dx, g.top + r * 0.32), Offset(c.dx + r * 0.12, g.top)), stripe);
      case Cheeks.spots:
        final spot = Paint()..color = _dark(skinColor(l), 0.22).withValues(alpha: 0.7);
        for (final (dx, dy, k) in const [(-0.62, -0.45, 0.16), (0.55, -0.6, 0.12), (0.72, 0.15, 0.1), (-0.78, 0.25, 0.09), (0.1, -0.78, 0.1)]) {
          canvas.drawCircle(Offset(c.dx + g.rx * dx, c.dy + g.ry * dy), r * k, spot);
        }
      case Cheeks.bandaid:
        canvas.save();
        canvas.translate(c.dx + cheekX, cheekY - r * 0.02);
        canvas.rotate(-0.6);
        final band = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: r * 0.42, height: r * 0.16), Radius.circular(r * 0.08));
        canvas.drawRRect(band, Paint()..color = const Color(0xFFF7C99B));
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: r * 0.14, height: r * 0.14), Paint()..color = const Color(0xFFE8A878));
        canvas.restore();
      case Cheeks.heart:
        canvas.drawPath(_heart(Offset(c.dx + cheekX, cheekY), r * 0.12), Paint()..color = const Color(0xFFFF4D7E));
        for (final side in [-1.0]) {
          canvas.drawOval(Rect.fromCenter(center: Offset(c.dx + side * cheekX, cheekY), width: r * 0.3, height: r * 0.18),
              Paint()..color = const Color(0x55FF6F91));
        }
      case Cheeks.star:
        canvas.drawPath(_star(Offset(c.dx + cheekX, cheekY), r * 0.14), Paint()..color = const Color(0xFFFFC21A));
        canvas.drawPath(_star(Offset(c.dx + cheekX, cheekY), r * 0.14), _stroke(r * 0.025, const Color(0xFFB87800)));
      case Cheeks.bolt:
        final bolt = Path()
          ..moveTo(c.dx + g.rx * 0.5, c.dy - g.ry * 0.62)
          ..lineTo(c.dx + g.rx * 0.22, c.dy - g.ry * 0.05)
          ..lineTo(c.dx + g.rx * 0.42, c.dy - g.ry * 0.05)
          ..lineTo(c.dx + g.rx * 0.2, c.dy + g.ry * 0.45)
          ..lineTo(c.dx + g.rx * 0.68, c.dy - g.ry * 0.18)
          ..lineTo(c.dx + g.rx * 0.48, c.dy - g.ry * 0.18)
          ..lineTo(c.dx + g.rx * 0.7, c.dy - g.ry * 0.62)
          ..close();
        canvas.drawPath(bolt, Paint()..color = const Color(0xCC3FA9F5));
        canvas.drawPath(bolt, _stroke(r * 0.025, const Color(0xCCE8344E)));
      case Cheeks.gems:
        for (final side in [-1.0, 1.0]) {
          for (var i = 0; i < 3; i++) {
            final at = Offset(c.dx + side * (g.rx * 0.32 + r * 0.1 * i), c.dy + g.ry * 0.2 + r * 0.03 * i);
            final gem = Path()
              ..moveTo(at.dx, at.dy - r * 0.06)
              ..lineTo(at.dx + r * 0.045, at.dy)
              ..lineTo(at.dx, at.dy + r * 0.06)
              ..lineTo(at.dx - r * 0.045, at.dy)
              ..close();
            canvas.drawPath(gem, Paint()..color = [const Color(0xFF4CD6F0), const Color(0xFFFF6FD8), const Color(0xFF9B7BFF)][i]);
          }
        }
    }
  }

  static Path _heart(Offset at, double s) {
    final p = Path()..moveTo(at.dx, at.dy + s * 0.9);
    p.cubicTo(at.dx - s * 1.3, at.dy, at.dx - s * 0.6, at.dy - s * 1.1, at.dx, at.dy - s * 0.35);
    p.cubicTo(at.dx + s * 0.6, at.dy - s * 1.1, at.dx + s * 1.3, at.dy, at.dx, at.dy + s * 0.9);
    return p..close();
  }

  static Path _star(Offset at, double s, {int points = 5, double dent = 0.45}) {
    final p = Path();
    for (var i = 0; i < points * 2; i++) {
      final a = -math.pi / 2 + i * math.pi / points;
      final d = i.isEven ? s : s * dent;
      final q = at + Offset(math.cos(a) * d, math.sin(a) * d);
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    return p..close();
  }

  static bool _darkSkin(AvatarLook l) => l.skin == Skin.night || l.skin == Skin.cocoa || l.skin == Skin.galaxy;

  static void _eyes(Canvas canvas, _Geo g, AvatarLook l, Expression expression, double ex, double ey) {
    final c = g.c, r = g.r;
    var style = l.eyes;
    if (expression == Expression.wow && {EyeStyle.happy, EyeStyle.sleepy, EyeStyle.wink, EyeStyle.cool}.contains(style)) {
      style = EyeStyle.wide;
    }
    if (expression != Expression.happy && {EyeStyle.hearts, EyeStyle.stars, EyeStyle.swirl}.contains(style)) {
      style = EyeStyle.dots;
    }
    final ink = Paint()..color = _darkSkin(l) ? const Color(0xFF141022) : _ink;
    final white = Paint()..color = Colors.white;
    final arc = _stroke(r * 0.1, ink.color);

    if (style == EyeStyle.cyclops) {
      final at = Offset(c.dx, ey);
      canvas.drawCircle(at, r * 0.3, white);
      canvas.drawCircle(at, r * 0.3, _stroke(r * 0.04, _ink));
      canvas.drawCircle(at + Offset(0, r * 0.04), r * 0.17, Paint()..color = const Color(0xFF2EC9A0));
      canvas.drawCircle(at + Offset(0, r * 0.04), r * 0.09, ink);
      canvas.drawCircle(at + Offset(-r * 0.06, -r * 0.04), r * 0.05, white);
      return;
    }
    if (style == EyeStyle.laser) {
      final band = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(c.dx, ey), width: ex * 2 + r * 0.5, height: r * 0.24), Radius.circular(r * 0.12));
      canvas.drawRRect(band, Paint()..color = const Color(0xFF26203A));
      canvas.drawRRect(
          band.deflate(r * 0.045),
          Paint()
            ..color = const Color(0xFFFF2E5B)
            ..maskFilter = MaskFilter.blur(BlurStyle.solid, r * 0.05));
      canvas.drawLine(Offset(c.dx - ex, ey - r * 0.03), Offset(c.dx - ex * 0.3, ey - r * 0.03), _stroke(r * 0.03, Colors.white.withValues(alpha: 0.8)));
      return;
    }
    for (final side in [-1.0, 1.0]) {
      final at = Offset(c.dx + side * ex, ey);
      switch (style) {
        case EyeStyle.hearts:
          canvas.drawPath(_heart(at, r * 0.15), Paint()..color = const Color(0xFFFF4D7E));
          canvas.drawCircle(at + Offset(-r * 0.05, -r * 0.05), r * 0.035, white);
        case EyeStyle.stars:
          canvas.drawPath(_star(at, r * 0.18), Paint()..color = const Color(0xFFFFC21A));
          canvas.drawPath(_star(at, r * 0.18), _stroke(r * 0.03, const Color(0xFFB87800)));
        case EyeStyle.swirl:
          final spiral = Path()..moveTo(at.dx, at.dy);
          for (var t = 0.0; t < math.pi * 4; t += 0.3) {
            final d = r * 0.012 * t;
            spiral.lineTo(at.dx + math.cos(t * side) * d, at.dy + math.sin(t * side) * d);
          }
          canvas.drawPath(spiral, _stroke(r * 0.05, ink.color));
        case EyeStyle.happy:
          canvas.drawArc(Rect.fromCenter(center: at + Offset(0, r * 0.05), width: r * 0.3, height: r * 0.3), math.pi * 1.1,
              math.pi * 0.8, false, arc);
        case EyeStyle.sleepy:
          canvas.drawArc(Rect.fromCenter(center: at + Offset(0, -r * 0.04), width: r * 0.3, height: r * 0.22), math.pi * 0.1,
              math.pi * 0.8, false, arc);
        case EyeStyle.wink when side > 0:
          canvas.drawArc(Rect.fromCenter(center: at + Offset(0, r * 0.05), width: r * 0.3, height: r * 0.3), math.pi * 1.1,
              math.pi * 0.8, false, arc);
        case EyeStyle.cool:
          final lid = Path()
            ..moveTo(at.dx - r * 0.15, at.dy - r * 0.02)
            ..lineTo(at.dx + r * 0.15, at.dy - r * 0.02)
            ..arcToPoint(Offset(at.dx - r * 0.15, at.dy - r * 0.02), radius: Radius.circular(r * 0.15))
            ..close();
          canvas.drawPath(lid, ink);
          canvas.drawLine(at + Offset(-r * 0.2, -r * 0.03), at + Offset(r * 0.2, -r * 0.05), _stroke(r * 0.06, ink.color));
          canvas.drawCircle(at + Offset(-r * 0.04, r * 0.05), r * 0.03, white);
        case EyeStyle.wide:
          canvas.drawCircle(at, r * 0.17, white);
          canvas.drawCircle(at, r * 0.17, _stroke(r * 0.03, _ink.withValues(alpha: 0.6)));
          canvas.drawCircle(at + Offset(0, r * 0.02), r * 0.08, ink);
          canvas.drawCircle(at + Offset(-r * 0.03, -r * 0.01), r * 0.025, white);
        case EyeStyle.big || EyeStyle.anime:
          final anime = style == EyeStyle.anime;
          final w = r * (anime ? 0.27 : 0.3), h = r * (anime ? 0.4 : 0.34);
          canvas.drawOval(Rect.fromCenter(center: at, width: w, height: h), ink);
          canvas.drawOval(
              Rect.fromCenter(center: at + Offset(0, h * 0.18), width: w * 0.72, height: h * 0.5),
              Paint()..color = anime ? const Color(0xFF7B5CFF) : const Color(0xFF4A90E2).withValues(alpha: 0.8));
          canvas.drawCircle(at + Offset(-w * 0.2, -h * 0.2), w * 0.24, white);
          canvas.drawCircle(at + Offset(w * 0.2, h * 0.2), w * 0.1, white);
        case _:
          // Dots (and the open eye of a wink), with lashes if chosen.
          final w = r * 0.19, h = expression == Expression.wow ? r * 0.3 : r * 0.25;
          canvas.drawOval(Rect.fromCenter(center: at, width: w, height: h), ink);
          canvas.drawCircle(at + Offset(-w * 0.18, -h * 0.2), w * 0.22, white);
          if (style == EyeStyle.lashes) {
            final lash = _stroke(r * 0.035, ink.color);
            for (var i = 0; i < 3; i++) {
              final a = -math.pi / 2 + side * (0.35 + i * 0.35);
              canvas.drawLine(at + Offset(math.cos(a) * w * 0.5, math.sin(a) * h * 0.5),
                  at + Offset(math.cos(a) * w * 0.95, math.sin(a) * h * 0.85), lash);
            }
          }
      }
    }
  }

  static void _brows(Canvas canvas, _Geo g, AvatarLook l, Expression expression, double ex, double ey) {
    var style = l.brows;
    if (expression == Expression.sad) style = Brows.worried;
    if (style == Brows.none || l.eyes == EyeStyle.laser) return;
    final c = g.c, r = g.r;
    final hair = l.hair == Hair.none || l.hairColor == HairColor.rainbow || l.hairColor == HairColor.galaxy
        ? _ink
        : _dark(l.hairColor.color, 0.3);
    final y = ey - r * (l.eyes == EyeStyle.cyclops ? 0.42 : 0.27);
    final thick = style == Brows.thick || style == Brows.uni;
    final pen = _stroke(r * (thick ? 0.1 : 0.06), hair);
    if (style == Brows.uni) {
      final p = Path()
        ..moveTo(c.dx - ex - r * 0.16, y + r * 0.02)
        ..quadraticBezierTo(c.dx - ex * 0.5, y - r * 0.08, c.dx, y)
        ..quadraticBezierTo(c.dx + ex * 0.5, y - r * 0.08, c.dx + ex + r * 0.16, y + r * 0.02);
      canvas.drawPath(p, pen);
      return;
    }
    for (final side in [-1.0, 1.0]) {
      final inner = Offset(c.dx + side * (ex - r * 0.13), y);
      final outer = Offset(c.dx + side * (ex + r * 0.14), y);
      switch (style) {
        case Brows.angry:
          canvas.drawLine(inner + Offset(0, r * 0.06), outer - Offset(0, r * 0.05), pen);
        case Brows.worried:
          canvas.drawLine(inner - Offset(0, r * 0.06), outer + Offset(0, r * 0.03), pen);
        case _:
          final p = Path()
            ..moveTo(inner.dx, inner.dy)
            ..quadraticBezierTo((inner.dx + outer.dx) / 2, y - r * 0.08, outer.dx, outer.dy + r * 0.02);
          canvas.drawPath(p, pen);
      }
    }
  }

  static void _nose(Canvas canvas, _Geo g, AvatarLook l) {
    final c = g.c, r = g.r;
    final at = Offset(c.dx, c.dy + g.ry * 0.14);
    final base = skinColor(l);
    switch (l.nose) {
      case Nose.none:
        break;
      case Nose.dot:
        canvas.drawOval(Rect.fromCenter(center: at, width: r * 0.14, height: r * 0.1), Paint()..color = _ink);
      case Nose.button:
        canvas.drawCircle(at, r * 0.08, Paint()..color = _dark(base, 0.18));
        canvas.drawCircle(at + Offset(-r * 0.025, -r * 0.025), r * 0.025, Paint()..color = Colors.white.withValues(alpha: 0.6));
      case Nose.round:
        canvas.drawOval(Rect.fromCenter(center: at, width: r * 0.28, height: r * 0.2), Paint()..color = _ink);
        canvas.drawOval(Rect.fromCenter(center: at + Offset(-r * 0.05, -r * 0.04), width: r * 0.08, height: r * 0.05),
            Paint()..color = Colors.white.withValues(alpha: 0.6));
      case Nose.cat:
        canvas.drawPath(_tri(at + Offset(-r * 0.09, -r * 0.03), at + Offset(r * 0.09, -r * 0.03), at + Offset(0, r * 0.07)),
            Paint()..color = const Color(0xFFFF6F91));
      case Nose.snout:
        final snout = Rect.fromCenter(center: at + Offset(0, r * 0.08), width: r * 0.6, height: r * 0.4);
        canvas.drawOval(snout, Paint()..color = _dark(base, 0.15));
        for (final side in [-1.0, 1.0]) {
          canvas.drawOval(Rect.fromCenter(center: snout.center + Offset(side * r * 0.11, 0), width: r * 0.09, height: r * 0.15),
              Paint()..color = _dark(base, 0.55));
        }
      case Nose.beak:
        canvas.drawPath(_tri(at + Offset(-r * 0.15, -r * 0.02), at + Offset(r * 0.15, -r * 0.02), at + Offset(0, r * 0.24)),
            Paint()..color = const Color(0xFFFF9A1A));
      case Nose.clown:
        canvas.drawCircle(at, r * 0.14, Paint()..color = const Color(0xFFFF3B4E));
        canvas.drawCircle(at + Offset(-r * 0.04, -r * 0.05), r * 0.04, Paint()..color = Colors.white.withValues(alpha: 0.8));
    }
  }

  static void _mouth(Canvas canvas, _Geo g, AvatarLook l, Expression expression) {
    if (l.nose == Nose.beak && l.mouth == Mouth.smile && expression == Expression.happy) return;
    final c = g.c, r = g.r;
    final low = l.nose == Nose.snout || l.nose == Nose.beak ? r * 0.12 : 0.0;
    final at = Offset(c.dx, c.dy + g.ry * 0.36 + low);
    final ink = _ink;
    final inside = Paint()..color = const Color(0xFF7A2E3E);
    final tongue = Paint()..color = const Color(0xFFFF7B95);
    final white = Paint()..color = Colors.white;
    final pen = _stroke(r * 0.07, ink);
    if (expression == Expression.sad) {
      canvas.drawArc(Rect.fromCenter(center: at + Offset(0, r * 0.12), width: r * 0.34, height: r * 0.22), math.pi * 1.15,
          math.pi * 0.7, false, pen);
      return;
    }
    if (expression == Expression.wow || l.mouth == Mouth.oh) {
      canvas.drawOval(Rect.fromCenter(center: at + Offset(0, r * 0.04), width: r * 0.18, height: r * 0.24), inside);
      return;
    }
    Path open(double w, double h) => Path()
      ..moveTo(at.dx - w, at.dy - r * 0.02)
      ..quadraticBezierTo(at.dx, at.dy - r * 0.06, at.dx + w, at.dy - r * 0.02)
      ..quadraticBezierTo(at.dx + w * 0.9, at.dy + h, at.dx, at.dy + h)
      ..quadraticBezierTo(at.dx - w * 0.9, at.dy + h, at.dx - w, at.dy - r * 0.02)
      ..close();
    switch (l.mouth) {
      case Mouth.smile:
        canvas.drawArc(Rect.fromCenter(center: at + Offset(0, -r * 0.06), width: r * 0.36, height: r * 0.26), math.pi * 0.15,
            math.pi * 0.7, false, pen);
      case Mouth.smirk:
        final p = Path()
          ..moveTo(at.dx - r * 0.16, at.dy + r * 0.02)
          ..quadraticBezierTo(at.dx + r * 0.04, at.dy + r * 0.08, at.dx + r * 0.2, at.dy - r * 0.06);
        canvas.drawPath(p, pen);
      case Mouth.cat:
        final p = Path()
          ..moveTo(at.dx - r * 0.18, at.dy - r * 0.02)
          ..quadraticBezierTo(at.dx - r * 0.09, at.dy + r * 0.1, at.dx, at.dy - r * 0.01)
          ..quadraticBezierTo(at.dx + r * 0.09, at.dy + r * 0.1, at.dx + r * 0.18, at.dy - r * 0.02);
        canvas.drawPath(p, _stroke(r * 0.055, ink));
      case Mouth.tongue:
        canvas.drawArc(Rect.fromCenter(center: at + Offset(0, -r * 0.06), width: r * 0.36, height: r * 0.26), math.pi * 0.15,
            math.pi * 0.7, false, pen);
        final t = RRect.fromRectAndCorners(Rect.fromLTWH(at.dx - r * 0.02, at.dy + r * 0.04, r * 0.16, r * 0.17),
            bottomLeft: Radius.circular(r * 0.08), bottomRight: Radius.circular(r * 0.08));
        canvas.drawRRect(t, tongue);
        canvas.drawLine(Offset(at.dx + r * 0.06, at.dy + r * 0.06), Offset(at.dx + r * 0.06, at.dy + r * 0.13),
            _stroke(r * 0.02, const Color(0xFFD94F6A)));
      case Mouth.laugh:
        final m = open(r * 0.22, r * 0.3);
        canvas.drawPath(m, inside);
        canvas.save();
        canvas.clipPath(m);
        canvas.drawCircle(at + Offset(0, r * 0.32), r * 0.15, tongue);
        canvas.drawRect(Rect.fromLTWH(at.dx - r * 0.22, at.dy - r * 0.06, r * 0.44, r * 0.07), white);
        canvas.restore();
      case Mouth.grin || Mouth.braces || Mouth.gold || Mouth.fangs || Mouth.buck:
        final w = l.mouth == Mouth.buck ? r * 0.17 : r * 0.24;
        final m = open(w, r * 0.2);
        canvas.drawPath(m, inside);
        canvas.save();
        canvas.clipPath(m);
        canvas.drawCircle(at + Offset(0, r * 0.24), r * 0.1, tongue);
        switch (l.mouth) {
          case Mouth.buck:
            canvas.drawRect(Rect.fromLTWH(at.dx - r * 0.08, at.dy - r * 0.05, r * 0.16, r * 0.12), white);
            canvas.drawLine(Offset(at.dx, at.dy - r * 0.05), Offset(at.dx, at.dy + r * 0.07), _stroke(r * 0.015, const Color(0x55000000)));
          case Mouth.fangs:
            break;
          case _:
            canvas.drawRect(Rect.fromLTWH(at.dx - w, at.dy - r * 0.06, w * 2, r * 0.09), white);
        }
        if (l.mouth == Mouth.gold) {
          canvas.drawRect(Rect.fromLTWH(at.dx + r * 0.03, at.dy - r * 0.05, r * 0.07, r * 0.08), Paint()..color = const Color(0xFFFFC21A));
        }
        canvas.restore();
        if (l.mouth == Mouth.fangs) {
          for (final side in [-1.0, 1.0]) {
            canvas.drawPath(
                _tri(Offset(at.dx + side * r * 0.14, at.dy - r * 0.03), Offset(at.dx + side * r * 0.04, at.dy - r * 0.03),
                    Offset(at.dx + side * r * 0.09, at.dy + r * 0.1)),
                white);
          }
        }
        if (l.mouth == Mouth.braces) {
          canvas.drawLine(Offset(at.dx - w * 0.9, at.dy - r * 0.01), Offset(at.dx + w * 0.9, at.dy - r * 0.01),
              _stroke(r * 0.025, const Color(0xFF9AA4B8)));
          for (var i = -2; i <= 2; i++) {
            canvas.drawRect(Rect.fromCenter(center: Offset(at.dx + i * w * 0.35, at.dy - r * 0.01), width: r * 0.04, height: r * 0.04),
                Paint()..color = const Color(0xFF6FD3FF));
          }
        }
      case Mouth.oh:
        break;
    }
  }
}

/// Paints an [AvatarLook] filling a square.
class AvatarPainter extends CustomPainter {
  AvatarPainter(this.look, {this.expression = Expression.happy, this.background = true});
  final AvatarLook look;
  final Expression expression;
  final bool background;

  @override
  void paint(Canvas canvas, Size size) => AvatarArt.paint(canvas, size, look, expression: expression, backdrop: background);

  @override
  bool shouldRepaint(AvatarPainter old) => old.look != look || old.expression != expression || old.background != background;
}

/// A built character in a circle, [size] wide.
class AvatarFace extends StatelessWidget {
  const AvatarFace({super.key, required this.look, required this.size, this.expression = Expression.happy});
  final AvatarLook look;
  final double size;
  final Expression expression;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: AvatarPainter(look, expression: expression));
}
