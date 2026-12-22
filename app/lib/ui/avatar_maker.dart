import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import 'characters.dart';

// Blop: Bubblop's own character, a squishy, glossy bubble creature with a
// little curl on top. Every player dresses up their own Blop for their
// profile: colour, body shape, what's on top, markings, eyes, brows, mouth,
// cheeks, pose, hat, an extra and a backdrop. Basic parts are free; the
// fancy ones are bought once with coins (lookPartId). Board pieces keep
// using [Look] and [CharacterArt].

/// Body colour. The special ones are gradients.
enum Skin implements LookPart {
  sky('Sky', 0, Color(0xFF6CC4FF)),
  bubblegum('Bubblegum', 0, Color(0xFFFF8FC0)),
  mint('Mint', 0, Color(0xFF5FE0B0)),
  lemon('Lemon', 0, Color(0xFFFFD84D)),
  tangerine('Tangerine', 0, Color(0xFFFF9F45)),
  grape('Grape', 0, Color(0xFF9B7BFF)),
  aqua('Aqua', 0, Color(0xFF3FD6E0)),
  coral('Coral', 0, Color(0xFFFF7A6B)),
  lime('Lime', 0, Color(0xFFA6E05A)),
  lilac('Lilac', 0, Color(0xFFCDB2FF)),
  peach('Peach', 0, Color(0xFFFFBE9E)),
  cloud('Cloud', 0, Color(0xFFF2F0FA)),
  midnight('Midnight', 0, Color(0xFF454A80)),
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

/// Blop's body.
enum BodyShape implements LookPart {
  bubble('Bubble', 0),
  drop('Drop', 0),
  bean('Bean', 0),
  mochi('Mochi', 0),
  jelly('Jelly', 200),
  cloud('Cloud', 250),
  heart('Heart', 300),
  ghost('Ghost', 300);

  const BodyShape(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

/// What grows on top: Blop's own curl, or something else.
enum Topper implements LookPart {
  curl('Curl', 0),
  none('None', 0),
  twins('Twin curls', 0),
  sprout('Sprout', 0),
  antenna('Antenna', 0),
  bubbles('Bubbles', 0),
  cat('Cat ears', 0),
  bunny('Bunny ears', 0),
  bear('Bear ears', 0),
  horns('Little horns', 200),
  dino('Dino spikes', 300),
  unicorn('Unicorn horn', 350),
  flame('Flame', 400),
  wings('Wings', 450);

  const Topper(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

/// Markings on the body.
enum Marking implements LookPart {
  none('None', 0),
  belly('Belly', 0),
  spots('Spots', 0),
  stripes('Stripes', 0),
  freckles('Dots', 0),
  heart('Heart tummy', 0),
  zigzag('Zigzag', 200),
  sprinkles('Sprinkles', 250),
  icing('Icing', 300),
  split('Two-tone', 300),
  stars('Stars', 350),
  sparkle('Sparkle', 400);

  const Marking(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

enum EyeStyle implements LookPart {
  big('Shiny', 0),
  dots('Dots', 0),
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

enum Cheeks implements LookPart {
  none('None', 0),
  blush('Blush', 0),
  freckles('Freckles', 0),
  whiskers('Whiskers', 0),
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

/// What Blop does with its little arms.
enum Pose implements LookPart {
  wave('Wave', 0),
  none('No arms', 0),
  rest('Arms down', 0),
  cheer('Cheer', 0),
  squish('Squish', 0),
  bubble('Bubble', 0),
  heart('Heart', 200),
  lolly('Lollipop', 250),
  wand('Star wand', 300),
  hips('Hands on hips', 0),
  thumbs('Thumbs up', 0),
  flower('Flower', 150),
  balloon('Balloon', 200),
  gift('Gift', 250),
  candyCane('Candy cane', 250);

  const Pose(this.label, this.price);
  @override
  final String label;
  @override
  final int price;
}

/// A player's Blop. Saved (and sent to the leaderboard) as "~" and one
/// letter per part: 13 letters.
@immutable
class AvatarLook {
  const AvatarLook({
    this.skin = Skin.sky,
    this.shape = BodyShape.bubble,
    this.topper = Topper.curl,
    this.marking = Marking.belly,
    this.eyes = EyeStyle.big,
    this.brows = Brows.none,
    this.mouth = Mouth.laugh,
    this.cheeks = Cheeks.blush,
    this.pose = Pose.wave,
    this.hat = Hat.none,
    this.extra = Extra.none,
    this.backdrop = Backdrop.soft,
  });

  final Skin skin;
  final BodyShape shape;
  final Topper topper;
  final Marking marking;
  final EyeStyle eyes;
  final Brows brows;
  final Mouth mouth;
  final Cheeks cheeks;
  final Pose pose;
  final Hat hat;
  final Extra extra;
  final Backdrop backdrop;

  /// Every part's options, in saving order.
  static const slots = <List<LookPart>>[
    Skin.values,
    BodyShape.values,
    Topper.values,
    Marking.values,
    EyeStyle.values,
    Brows.values,
    Mouth.values,
    Cheeks.values,
    Pose.values,
    Hat.values,
    Extra.values,
    Backdrop.values,
  ];

  List<LookPart> get parts => [skin, shape, topper, marking, eyes, brows, mouth, cheeks, pose, hat, extra, backdrop];

  static const _digits = '0123456789abcdefghijklmnopqrstuvwxyz';

  String encode() => '~${parts.map((p) => _digits[(p as Enum).index]).join()}';

  static AvatarLook _fromParts(List<LookPart> p) => AvatarLook(
        skin: p[0] as Skin,
        shape: p[1] as BodyShape,
        topper: p[2] as Topper,
        marking: p[3] as Marking,
        eyes: p[4] as EyeStyle,
        brows: p[5] as Brows,
        mouth: p[6] as Mouth,
        cheeks: p[7] as Cheeks,
        pose: p[8] as Pose,
        hat: p[9] as Hat,
        extra: p[10] as Extra,
        backdrop: p[11] as Backdrop,
      );

  /// Reads a saved Blop. Older saves (a face like "@0a32..." or an animal
  /// like "fox:3a102") turn into a Blop that keeps what it can.
  static AvatarLook parse(String? text) {
    final s = text ?? '';
    if (s.startsWith('@')) return _fromFace(s.substring(1));
    if (!s.startsWith('~')) return _fromAnimal(Look.parse(s));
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

  /// A random Blop from the parts [canUse] allows.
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

  /// Faces from the earlier character maker ("@" + skin, head, ears, hair,
  /// hair colour, eyes, brows, mouth, nose, cheeks, hat, extra, backdrop).
  static AvatarLook _fromFace(String code) {
    T? named<T extends Enum>(List<T> values, String name) => values.where((v) => v.name == name).firstOrNull;
    T byIndex<T>(List<T> values, int i) {
      final n = i < code.length ? _digits.indexOf(code[i]) : 0;
      return n >= 0 && n < values.length ? values[n] : values.first;
    }

    const oldSkins = ['peach', 'tan', 'brown', 'cocoa', 'cream', 'orange', 'lemon', 'pink', 'slime', 'mint', 'sky', 'lilac', 'stone', 'night', 'gold', 'ice', 'lava', 'galaxy', 'rainbow'];
    const skinFor = {'tan': 'tangerine', 'brown': 'tangerine', 'cocoa': 'midnight', 'cream': 'cloud', 'orange': 'tangerine', 'pink': 'bubblegum', 'slime': 'lime', 'stone': 'cloud', 'night': 'midnight'};
    const oldEyes = ['dots', 'big', 'happy', 'wink', 'sleepy', 'cool', 'lashes', 'wide', 'anime', 'hearts', 'stars', 'swirl', 'cyclops', 'laser'];
    const oldEars = ['none', 'human', 'cat', 'bear', 'bunny', 'mouse', 'puppy', 'fox', 'elf', 'horns', 'antennae', 'antlers', 'dragon', 'unicorn', 'wings'];
    const topFor = {'cat': Topper.cat, 'fox': Topper.cat, 'bear': Topper.bear, 'mouse': Topper.bear, 'puppy': Topper.bear, 'bunny': Topper.bunny, 'horns': Topper.horns, 'antennae': Topper.antenna, 'dragon': Topper.dino, 'unicorn': Topper.unicorn, 'wings': Topper.wings};
    const oldCheeks = ['none', 'blush', 'freckles', 'whiskers', 'stripes', 'spots', 'bandaid', 'heart', 'star', 'bolt', 'gems'];
    String old(List<String> names, int i) => byIndex(names, i);

    final skinName = old(oldSkins, 0);
    final cheekName = old(oldCheeks, 9);
    return AvatarLook(
      skin: named(Skin.values, skinFor[skinName] ?? skinName) ?? Skin.sky,
      topper: topFor[old(oldEars, 2)] ?? Topper.curl,
      marking: cheekName == 'spots' ? Marking.spots : (cheekName == 'stripes' ? Marking.stripes : Marking.belly),
      eyes: named(EyeStyle.values, old(oldEyes, 5)) ?? EyeStyle.big,
      brows: byIndex(Brows.values, 6),
      mouth: byIndex(Mouth.values, 7),
      cheeks: named(Cheeks.values, cheekName) ?? Cheeks.blush,
      hat: byIndex(Hat.values, 10),
      extra: byIndex(Extra.values, 11),
      backdrop: byIndex(Backdrop.values, 12),
    );
  }

  /// The old animal characters as Blops.
  static AvatarLook _fromAnimal(Look old) {
    final base = switch (old.character) {
      Character.cat => const AvatarLook(skin: Skin.tangerine, topper: Topper.cat, mouth: Mouth.cat, cheeks: Cheeks.whiskers),
      Character.dog => const AvatarLook(skin: Skin.peach, topper: Topper.bear, mouth: Mouth.tongue),
      Character.bunny => const AvatarLook(skin: Skin.cloud, topper: Topper.bunny, mouth: Mouth.buck),
      Character.bear => const AvatarLook(skin: Skin.tangerine, topper: Topper.bear, eyes: EyeStyle.happy),
      Character.frog => const AvatarLook(skin: Skin.lime, shape: BodyShape.mochi, mouth: Mouth.grin),
      Character.chick => const AvatarLook(skin: Skin.lemon, topper: Topper.sprout, eyes: EyeStyle.happy),
      Character.panda => const AvatarLook(skin: Skin.cloud, topper: Topper.bear, marking: Marking.spots),
      Character.pig => const AvatarLook(skin: Skin.bubblegum, topper: Topper.bear, eyes: EyeStyle.happy),
      Character.fox => const AvatarLook(skin: Skin.tangerine, topper: Topper.cat, mouth: Mouth.cat, cheeks: Cheeks.whiskers),
      Character.penguin => const AvatarLook(skin: Skin.midnight, shape: BodyShape.bean),
      Character.koala => const AvatarLook(skin: Skin.lilac, topper: Topper.bear),
      Character.owl => const AvatarLook(skin: Skin.peach, topper: Topper.cat, eyes: EyeStyle.wide),
      Character.ghost => const AvatarLook(skin: Skin.cloud, shape: BodyShape.ghost, mouth: Mouth.oh),
      Character.alien => const AvatarLook(skin: Skin.lime, topper: Topper.antenna, eyes: EyeStyle.anime),
      Character.robot => const AvatarLook(skin: Skin.cloud, topper: Topper.antenna, eyes: EyeStyle.cool, mouth: Mouth.grin),
      Character.dino => const AvatarLook(skin: Skin.mint, topper: Topper.dino, mouth: Mouth.grin),
      Character.dragon => const AvatarLook(skin: Skin.coral, topper: Topper.horns, mouth: Mouth.grin),
      Character.unicorn => const AvatarLook(skin: Skin.cloud, topper: Topper.unicorn, eyes: EyeStyle.lashes),
    };
    return base.withPart(old.hat).withPart(old.extra).withPart(old.backdrop);
  }

  @override
  bool operator ==(Object other) => other is AvatarLook && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}

const _ink = Color(0xFF2B2340);

/// Blop's body outline and size.
class _Body {
  _Body(this.c, this.r, this.shape) {
    final cx = c.dx, cy = c.dy;
    switch (shape) {
      case BodyShape.bubble:
        rx = r;
        ry = r * 0.95;
        path = Path()..addOval(Rect.fromCenter(center: c, width: rx * 2, height: ry * 2));
      case BodyShape.bean:
        rx = r * 0.84;
        ry = r * 1.08;
        path = Path()..addOval(Rect.fromCenter(center: c, width: rx * 2, height: ry * 2));
      case BodyShape.drop:
        rx = r;
        ry = r;
        path = Path()
          ..moveTo(cx, cy - r * 1.32)
          ..cubicTo(cx + r * 0.22, cy - r * 0.98, cx + r * 1.02, cy - r * 0.58, cx + r, cy + r * 0.12)
          ..cubicTo(cx + r * 0.98, cy + r * 0.74, cx + r * 0.56, cy + r, cx, cy + r)
          ..cubicTo(cx - r * 0.56, cy + r, cx - r * 0.98, cy + r * 0.74, cx - r, cy + r * 0.12)
          ..cubicTo(cx - r * 1.02, cy - r * 0.58, cx - r * 0.22, cy - r * 0.98, cx, cy - r * 1.32)
          ..close();
      case BodyShape.mochi:
        rx = r * 1.14;
        ry = r * 0.86;
        path = Path()
          ..moveTo(cx - rx, cy + ry * 0.3)
          ..cubicTo(cx - rx, cy - ry * 1.43, cx + rx, cy - ry * 1.43, cx + rx, cy + ry * 0.3)
          ..cubicTo(cx + rx, cy + ry * 0.96, cx + rx * 0.6, cy + ry, cx, cy + ry)
          ..cubicTo(cx - rx * 0.6, cy + ry, cx - rx, cy + ry * 0.96, cx - rx, cy + ry * 0.3)
          ..close();
      case BodyShape.jelly:
        rx = r;
        ry = r;
        final p = Path()
          ..moveTo(cx - r, cy + r * 0.55)
          ..lineTo(cx - r, cy)
          ..arcToPoint(Offset(cx + r, cy), radius: Radius.circular(r))
          ..lineTo(cx + r, cy + r * 0.55);
        // A wobbly bottom with three drips.
        for (final (x, deep) in const [(0.6, 0.98), (0.0, 1.12), (-0.6, 0.94)]) {
          p.quadraticBezierTo(cx + (x + 0.28) * r, cy + r * 0.55, cx + (x + 0.16) * r, cy + r * (deep - 0.08));
          p.quadraticBezierTo(cx + x * r, cy + r * (deep + 0.14), cx + (x - 0.16) * r, cy + r * (deep - 0.08));
          p.quadraticBezierTo(cx + (x - 0.28) * r, cy + r * 0.55, cx + (x - 0.3) * r, cy + r * 0.6);
        }
        p.lineTo(cx - r, cy + r * 0.55);
        path = p..close();
      case BodyShape.cloud:
        rx = r * 1.06;
        ry = r * 0.98;
        var p = Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.78));
        for (var i = 0; i < 8; i++) {
          final a = -math.pi / 2 + i * math.pi * 2 / 8;
          p = Path.combine(PathOperation.union, p,
              Path()..addOval(Rect.fromCircle(center: c + Offset(math.cos(a) * r * 0.68, math.sin(a) * r * 0.62), radius: r * 0.36)));
        }
        path = p;
      case BodyShape.heart:
        rx = r * 1.05;
        ry = r;
        path = Path()
          ..moveTo(cx, cy + r * 1.02)
          ..cubicTo(cx - r * 0.5, cy + r * 0.72, cx - r * 1.14, cy + r * 0.3, cx - r * 1.06, cy - r * 0.32)
          ..cubicTo(cx - r * 0.98, cy - r * 0.98, cx - r * 0.2, cy - r * 1.08, cx, cy - r * 0.6)
          ..cubicTo(cx + r * 0.2, cy - r * 1.08, cx + r * 0.98, cy - r * 0.98, cx + r * 1.06, cy - r * 0.32)
          ..cubicTo(cx + r * 1.14, cy + r * 0.3, cx + r * 0.5, cy + r * 0.72, cx, cy + r * 1.02)
          ..close();
      case BodyShape.ghost:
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
  final BodyShape shape;
  late final double rx;
  late final double ry;
  late final Path path;

  /// The top of the round part (hats sit here).
  double get top => switch (shape) {
        BodyShape.heart => c.dy - r * 0.86,
        _ => c.dy - ry,
      };

  /// Where the curl grows from.
  double get tip => switch (shape) {
        BodyShape.drop => c.dy - r * 1.3,
        BodyShape.heart => c.dy - r * 0.6,
        _ => c.dy - ry,
      };
  double get bottom => c.dy + ry;
  Rect get bounds => Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
  bool get hasFeet => shape != BodyShape.jelly && shape != BodyShape.ghost;
}

/// Draws Blops ([AvatarLook]s).
abstract final class AvatarArt {
  static Color skinColor(AvatarLook l) => l.skin.color;

  static Paint skinPaint(AvatarLook l, Rect rect) {
    final paint = Paint()..color = l.skin.color;
    final r = rect.inflate(rect.width * 0.1);
    final base = l.skin.color;
    switch (l.skin) {
      case Skin.gold:
        paint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF3B0), Color(0xFFFFC93C), Color(0xFFE09A00)],
        ).createShader(r);
      case Skin.ice:
        paint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFBDE8FF), Color(0xFF6FBDF0)],
        ).createShader(r);
      case Skin.lava:
        paint.shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFD34D), Color(0xFFFF6A1A), Color(0xFFD6243F)],
        ).createShader(r);
      case Skin.galaxy:
        paint.shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFFA68BFF), Color(0xFF5B3FD9), Color(0xFF241660)],
        ).createShader(r);
      case Skin.rainbow:
        paint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF8FB8), Color(0xFFFFC94D), Color(0xFF8BE38A), Color(0xFF7FC8FF), Color(0xFFB59CFF)],
        ).createShader(r);
      case _:
        paint.shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(base, Colors.white, 0.28)!, base, Color.lerp(base, Colors.black, 0.1)!],
          stops: const [0, 0.5, 1],
        ).createShader(r);
    }
    return paint;
  }

  static Color _dark(Color c, [double k = 0.3]) => Color.lerp(c, Colors.black, k)!;
  static Color _light(Color c, [double k = 0.5]) => Color.lerp(c, Colors.white, k)!;

  /// A colour that stands out on the body, for markings and bits.
  static Color _accent(AvatarLook l) => switch (l.skin) {
        Skin.sky || Skin.aqua || Skin.ice => const Color(0xFFFFE27A),
        Skin.bubblegum || Skin.coral || Skin.peach => const Color(0xFFFFF3A8),
        Skin.mint || Skin.lime => const Color(0xFFFF9FC8),
        Skin.lemon || Skin.gold => const Color(0xFFFF8A5C),
        Skin.tangerine || Skin.lava => const Color(0xFFFFE27A),
        Skin.grape || Skin.lilac || Skin.galaxy || Skin.midnight => const Color(0xFF7FF0D8),
        Skin.cloud => const Color(0xFFFF9FC8),
        Skin.rainbow => Colors.white,
      };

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

  static bool _tallTop(AvatarLook l) =>
      {Hat.wizard, Hat.party, Hat.topHat, Hat.crown, Hat.chef}.contains(l.hat) ||
      (l.hat == Hat.none && {Topper.bunny, Topper.unicorn, Topper.antenna, Topper.flame, Topper.bubbles}.contains(l.topper)) ||
      (l.hat == Hat.none && l.shape == BodyShape.drop);

  /// The whole Blop filling the square [size], in its round backdrop.
  static void paint(Canvas canvas, Size size, AvatarLook l, {Expression expression = Expression.happy, bool backdrop = true}) {
    final s = size.width;
    final full = Offset(s / 2, s / 2);
    if (backdrop) {
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: full, radius: s / 2)));
      CharacterArt.drawBackdrop(canvas, Offset.zero & size, l.backdrop, Color.lerp(skinColor(l), Colors.white, 0.7)!);
    }
    final tall = _tallTop(l);
    final r = s * (tall ? 0.25 : 0.275);
    final c = Offset(s / 2, s * (tall ? 0.62 : 0.6));
    drawBlop(canvas, c, r, l, expression: expression);
    if (backdrop) canvas.restore();
  }

  /// Blop with a body of about radius [r] at [c].
  static void drawBlop(Canvas canvas, Offset c, double r, AvatarLook l, {Expression expression = Expression.happy}) {
    final g = _Body(c, r, l.shape);
    final base = skinColor(l);
    final edge = _dark(base, 0.45).withValues(alpha: 0.55);

    if (l.topper == Topper.wings) _wings(canvas, g, l);
    _topperBehind(canvas, g, l);
    _arms(canvas, g, l, front: false);
    if (g.hasFeet) {
      for (final side in [-1.0, 1.0]) {
        final foot = Rect.fromCenter(center: Offset(c.dx + side * g.rx * 0.42, g.bottom - r * 0.02), width: r * 0.46, height: r * 0.26);
        canvas.drawOval(foot, Paint()..color = _dark(base, 0.16));
        canvas.drawOval(foot, _stroke(r * 0.035, edge));
      }
    }
    // A soft shadow under the body.
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, g.bottom + r * 0.1), width: g.rx * 1.5, height: r * 0.16),
        Paint()..color = const Color(0x22000000));

    // The body: glossy, with markings and soft shading.
    canvas.drawPath(g.path, skinPaint(l, g.bounds));
    canvas.save();
    canvas.clipPath(g.path);
    _markings(canvas, g, l);
    final b = g.bounds;
    canvas.drawRect(
        b.inflate(r),
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.05, -0.2),
            radius: 0.95,
            colors: [Colors.transparent, Colors.transparent, _dark(base, 0.5).withValues(alpha: 0.28)],
            stops: const [0, 0.7, 1],
          ).createShader(b));
    // Light bouncing up from below.
    canvas.drawArc(Rect.fromCenter(center: c + Offset(0, g.ry * 0.05), width: g.rx * 1.7, height: g.ry * 1.8), math.pi * 0.2, math.pi * 0.6, false,
        _stroke(r * 0.07, Colors.white.withValues(alpha: 0.22 * Palette.shine)));
    canvas.restore();
    canvas.drawPath(g.path, _stroke(r * 0.045, edge));

    // The bubble shine that makes Blop a Blop.
    canvas.save();
    canvas.translate(c.dx - g.rx * 0.5, c.dy - g.ry * 0.56);
    canvas.rotate(-0.62);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 0.5, height: r * 0.2), Paint()..color = Colors.white.withValues(alpha: 0.8 * Palette.shine));
    canvas.restore();
    canvas.drawCircle(Offset(c.dx - g.rx * 0.78, c.dy - g.ry * 0.16), r * 0.06, Paint()..color = Colors.white.withValues(alpha: 0.75 * Palette.shine));

    final ex = g.rx * 0.36;
    final ey = c.dy - g.ry * 0.06;
    _cheeks(canvas, g, l);
    _eyes(canvas, g, l, expression, ex, ey);
    _brows(canvas, g, l, expression, ex, ey);
    _mouth(canvas, g, l, expression);
    _topperFront(canvas, g, l);
    _arms(canvas, g, l, front: true);
    // Extras are placed from a head centre: face things (glasses, a
    // mustache) from the face, neck things (scarf, bow tie) on the tummy.
    final er = g.rx * 0.95;
    final neckThing = {Extra.scarf, Extra.bowTie, Extra.medal}.contains(l.extra);
    final at = neckThing ? Offset(c.dx, c.dy + g.ry * 0.6 - er * 0.95) : Offset(c.dx, c.dy - er * 0.1);
    CharacterArt.drawExtra(canvas, at, er, l.extra, ex, ey - at.dy);
    final hr = g.rx * 0.95;
    CharacterArt.drawHat(canvas, Offset(c.dx, g.top + hr * 0.84), hr, l.hat);
  }

  // --- Markings ------------------------------------------------------------

  static void _markings(Canvas canvas, _Body g, AvatarLook l) {
    final c = g.c, r = g.r;
    final base = skinColor(l);
    final light = Paint()..color = _light(base, 0.55).withValues(alpha: 0.9);
    final dark = Paint()..color = _dark(base, 0.18).withValues(alpha: 0.8);
    final accent = _accent(l);
    switch (l.marking) {
      case Marking.none:
        break;
      case Marking.belly:
        canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, c.dy + g.ry * 0.62), width: g.rx * 1.2, height: g.ry * 0.9), light);
      case Marking.spots:
        for (final (dx, dy, k) in const [(-0.7, -0.5, 0.17), (0.62, -0.62, 0.13), (0.8, 0.3, 0.14), (-0.82, 0.38, 0.11), (0.05, -0.86, 0.11), (-0.3, 0.8, 0.12), (0.45, 0.78, 0.1)]) {
          canvas.drawCircle(Offset(c.dx + g.rx * dx, c.dy + g.ry * dy), r * k, dark);
        }
      case Marking.stripes:
        for (final (dy, k) in const [(-0.78, 0.5), (-0.5, 0.35)]) {
          for (final side in [-1.0, 1.0]) {
            final p = Path()
              ..moveTo(c.dx + side * g.rx * 1.1, c.dy + g.ry * (dy - 0.08))
              ..quadraticBezierTo(c.dx + side * g.rx * (1.1 - k), c.dy + g.ry * dy, c.dx + side * g.rx * 1.1, c.dy + g.ry * (dy + 0.1));
            canvas.drawPath(p, dark);
          }
        }
        for (final dy in [0.35, 0.62]) {
          for (final side in [-1.0, 1.0]) {
            canvas.drawPath(
                _tri(Offset(c.dx + side * g.rx * 1.05, c.dy + g.ry * (dy - 0.09)), Offset(c.dx + side * g.rx * 0.62, c.dy + g.ry * dy),
                    Offset(c.dx + side * g.rx * 1.05, c.dy + g.ry * (dy + 0.09))),
                dark);
          }
        }
        canvas.drawPath(_tri(Offset(c.dx - r * 0.16, g.tip - r * 0.1), Offset(c.dx, g.top + r * 0.32), Offset(c.dx + r * 0.16, g.tip - r * 0.1)), dark);
      case Marking.freckles:
        final dot = Paint()..color = _light(base, 0.6);
        final rnd = math.Random(7);
        for (var i = 0; i < 26; i++) {
          final a = rnd.nextDouble() * math.pi * 2, d = 0.55 + rnd.nextDouble() * 0.45;
          final at = Offset(c.dx + math.cos(a) * g.rx * d, c.dy + math.sin(a) * g.ry * d);
          if ((at - Offset(c.dx, c.dy + g.ry * 0.1)).distance < r * 0.6) continue;
          canvas.drawCircle(at, r * (0.035 + rnd.nextDouble() * 0.03), dot);
        }
      case Marking.heart:
        canvas.drawPath(_heart(Offset(c.dx, c.dy + g.ry * 0.7), r * 0.3), light);
      case Marking.zigzag:
        final p = Path()..moveTo(c.dx - g.rx * 1.2, c.dy + g.ry * 0.5);
        for (var i = 0; i <= 8; i++) {
          p.lineTo(c.dx - g.rx * 1.2 + i * g.rx * 0.3, c.dy + g.ry * (i.isEven ? 0.38 : 0.6));
        }
        p
          ..lineTo(c.dx + g.rx * 1.3, c.dy + g.ry * 1.3)
          ..lineTo(c.dx - g.rx * 1.3, c.dy + g.ry * 1.3)
          ..close();
        canvas.drawPath(p, Paint()..color = accent.withValues(alpha: 0.9));
      case Marking.sprinkles:
        const colors = [Color(0xFFFF4D7E), Color(0xFFFFC21A), Color(0xFF3FA9F5), Color(0xFF3CC77E), Color(0xFFFFFFFF), Color(0xFF9B7BFF)];
        final rnd = math.Random(3);
        for (var i = 0; i < 30; i++) {
          final at = Offset(c.dx + (rnd.nextDouble() * 2 - 1) * g.rx, c.dy + (rnd.nextDouble() * 2 - 1.2) * g.ry);
          if ((at - Offset(c.dx, c.dy + g.ry * 0.12)).distance < r * 0.62) continue;
          final a = rnd.nextDouble() * math.pi;
          final d = Offset(math.cos(a), math.sin(a)) * r * 0.07;
          canvas.drawLine(at - d, at + d, _stroke(r * 0.055, colors[i % colors.length]));
        }
      case Marking.icing:
        final icing = Path()..moveTo(c.dx - g.rx * 1.3, g.tip - r * 0.4);
        icing.lineTo(c.dx - g.rx * 1.3, c.dy - g.ry * 0.38);
        for (final (x, deep) in const [(-0.85, 0.12), (-0.45, -0.18), (-0.05, 0.02), (0.35, -0.22), (0.75, 0.06)]) {
          icing.quadraticBezierTo(c.dx + g.rx * (x - 0.16), c.dy - g.ry * 0.38, c.dx + g.rx * (x - 0.06), c.dy + g.ry * deep);
          icing.arcToPoint(Offset(c.dx + g.rx * (x + 0.14), c.dy + g.ry * deep), radius: Radius.circular(g.rx * 0.1), clockwise: false);
          icing.quadraticBezierTo(c.dx + g.rx * (x + 0.2), c.dy - g.ry * 0.38, c.dx + g.rx * (x + 0.3), c.dy - g.ry * 0.4);
        }
        icing
          ..lineTo(c.dx + g.rx * 1.3, c.dy - g.ry * 0.4)
          ..lineTo(c.dx + g.rx * 1.3, g.tip - r * 0.4)
          ..close();
        canvas.drawPath(icing, Paint()..color = const Color(0xFFFFF4FA));
        canvas.drawPath(icing, _stroke(r * 0.03, const Color(0x33FF6F91)));
        const colors = [Color(0xFFFF4D7E), Color(0xFFFFC21A), Color(0xFF3FA9F5), Color(0xFF3CC77E)];
        for (final (i, (dx, dy)) in const [(-0.6, -0.72), (-0.2, -0.86), (0.3, -0.75), (0.65, -0.55), (0.0, -0.58), (-0.75, -0.5)].indexed) {
          final at = Offset(c.dx + g.rx * dx, c.dy + g.ry * dy);
          canvas.drawLine(at, at + Offset(r * 0.07, r * 0.05 * (i.isEven ? 1 : -1)), _stroke(r * 0.05, colors[i % 4]));
        }
      case Marking.split:
        canvas.drawRect(Rect.fromLTRB(c.dx, g.tip - r, c.dx + g.rx * 2, g.bottom + r), Paint()..color = accent.withValues(alpha: 0.85));
      case Marking.stars:
        for (final (dx, dy, k) in const [(-0.7, -0.45, 0.16), (0.68, -0.5, 0.12), (0.78, 0.4, 0.13), (-0.8, 0.42, 0.1), (0.15, -0.85, 0.09), (-0.35, 0.82, 0.1)]) {
          canvas.drawPath(_star(Offset(c.dx + g.rx * dx, c.dy + g.ry * dy), r * k), Paint()..color = const Color(0xFFFFE27A));
        }
      case Marking.sparkle:
        final rnd = math.Random(11);
        for (var i = 0; i < 16; i++) {
          final at = Offset(c.dx + (rnd.nextDouble() * 2 - 1) * g.rx, c.dy + (rnd.nextDouble() * 2 - 1.1) * g.ry);
          if ((at - Offset(c.dx, c.dy + g.ry * 0.1)).distance < r * 0.6) continue;
          canvas.drawPath(_star(at, r * (0.05 + rnd.nextDouble() * 0.07), points: 4, dent: 0.3), Paint()..color = Colors.white.withValues(alpha: 0.9));
        }
    }
    if (l.skin == Skin.galaxy) {
      final rnd = math.Random(5);
      for (var i = 0; i < 18; i++) {
        canvas.drawCircle(Offset(c.dx + (rnd.nextDouble() * 2 - 1) * g.rx, c.dy + (rnd.nextDouble() * 2 - 1) * g.ry), r * 0.018 * (1 + rnd.nextInt(2)),
            Paint()..color = Colors.white.withValues(alpha: 0.8));
      }
    }
  }

  // --- On top -------------------------------------------------------------

  /// Toppers that sit on the middle of the head hide under a hat.
  static bool _hiddenByHat(AvatarLook l) =>
      l.hat != Hat.none && {Topper.curl, Topper.twins, Topper.sprout, Topper.antenna, Topper.flame, Topper.unicorn, Topper.dino}.contains(l.topper);

  static void _wings(Canvas canvas, _Body g, AvatarLook l) {
    final c = g.c, r = g.r;
    final fill = Paint()..color = Colors.white;
    final line = _stroke(r * 0.035, const Color(0xFFB8C4E8));
    for (final side in [-1.0, 1.0]) {
      final root = Offset(c.dx + side * g.rx * 0.7, c.dy - g.ry * 0.05);
      for (var i = 0; i < 3; i++) {
        final p = Path()
          ..moveTo(root.dx, root.dy + r * 0.1 * i)
          ..quadraticBezierTo(root.dx + side * r * (0.9 - i * 0.12), root.dy - r * (0.75 - i * 0.3), root.dx + side * r * (0.75 - i * 0.12),
              root.dy + r * (0.05 + i * 0.22))
          ..quadraticBezierTo(root.dx + side * r * 0.4, root.dy + r * (0.25 + i * 0.12), root.dx, root.dy + r * (0.2 + i * 0.1))
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, line);
      }
    }
  }

  static void _curl(Canvas canvas, Offset at, double r, Color color, Color edge, double side) {
    final p = Path()
      ..moveTo(at.dx, at.dy + r * 0.1)
      ..cubicTo(at.dx - side * r * 0.04, at.dy - r * 0.2, at.dx + side * r * 0.32, at.dy - r * 0.34, at.dx + side * r * 0.3, at.dy - r * 0.14)
      ..cubicTo(at.dx + side * r * 0.28, at.dy - r * 0.02, at.dx + side * r * 0.12, at.dy - r * 0.04, at.dx + side * r * 0.14, at.dy - r * 0.15);
    canvas.drawPath(p, _stroke(r * 0.2, edge));
    canvas.drawPath(p, _stroke(r * 0.13, color));
  }

  static void _topperBehind(Canvas canvas, _Body g, AvatarLook l) {
    if (_hiddenByHat(l)) return;
    final c = g.c, r = g.r;
    final base = skinColor(l);
    final fill = skinPaint(l, g.bounds);
    final edge = _dark(base, 0.45).withValues(alpha: 0.55);
    final outline = _stroke(r * 0.04, edge);
    final inner = Paint()..color = const Color(0xFFFFA3C2);
    final earY = g.top + g.ry * 0.25;
    switch (l.topper) {
      case Topper.cat:
        for (final side in [-1.0, 1.0]) {
          final p = _tri(Offset(c.dx + side * g.rx * 0.95, earY + r * 0.1), Offset(c.dx + side * g.rx * 0.78, g.top - r * 0.36),
              Offset(c.dx + side * g.rx * 0.22, g.top + r * 0.05));
          canvas.drawPath(p, fill);
          canvas.drawPath(p, outline);
          canvas.drawPath(
              _tri(Offset(c.dx + side * g.rx * 0.8, earY), Offset(c.dx + side * g.rx * 0.74, g.top - r * 0.2),
                  Offset(c.dx + side * g.rx * 0.4, g.top + r * 0.08)),
              inner);
        }
      case Topper.bunny:
        for (final side in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(c.dx + side * g.rx * 0.4, g.top + r * 0.1);
          canvas.rotate(side * 0.18);
          final ear = Rect.fromCenter(center: Offset(0, -r * 0.5), width: r * 0.36, height: r * 1.0);
          canvas.drawOval(ear, fill);
          canvas.drawOval(ear, outline);
          canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.48), width: r * 0.18, height: r * 0.72), inner);
          canvas.restore();
        }
      case Topper.bear:
        for (final side in [-1.0, 1.0]) {
          final at = Offset(c.dx + side * g.rx * 0.68, g.top + r * 0.12);
          canvas.drawCircle(at, r * 0.25, fill);
          canvas.drawCircle(at, r * 0.25, outline);
          canvas.drawCircle(at, r * 0.13, inner);
        }
      case Topper.wings || Topper.none || Topper.curl || Topper.twins || Topper.sprout || Topper.antenna || Topper.bubbles:
        break;
      case Topper.horns:
        for (final side in [-1.0, 1.0]) {
          final p = Path()
            ..moveTo(c.dx + side * g.rx * 0.32, g.top + r * 0.12)
            ..quadraticBezierTo(c.dx + side * g.rx * 0.48, g.top - r * 0.3, c.dx + side * g.rx * 0.72, g.top - r * 0.36)
            ..quadraticBezierTo(c.dx + side * g.rx * 0.6, g.top - r * 0.05, c.dx + side * g.rx * 0.68, g.top + r * 0.2)
            ..close();
          canvas.drawPath(p, Paint()..color = const Color(0xFFFF4D5E));
          canvas.drawPath(p, _stroke(r * 0.035, const Color(0xFFB0203A)));
        }
      case Topper.dino:
        for (var i = -2; i <= 2; i++) {
          final a = -math.pi / 2 + i * 0.42;
          final at = Offset(c.dx + math.cos(a) * g.rx * 0.98, c.dy + math.sin(a) * g.ry * 0.98);
          final out = Offset(math.cos(a), math.sin(a));
          final side = Offset(-out.dy, out.dx);
          final s = r * (i == 0 ? 0.3 : 0.24);
          final p = _tri(at + side * s * 0.6 + out * r * 0.05, at + out * s * 1.3, at - side * s * 0.6 + out * r * 0.05);
          canvas.drawPath(p, Paint()..color = _accent(l));
          canvas.drawPath(p, _stroke(r * 0.03, edge));
        }
      case Topper.unicorn:
        final p = _tri(Offset(c.dx - r * 0.13, g.tip + r * 0.08), Offset(c.dx, g.tip - r * 0.62), Offset(c.dx + r * 0.13, g.tip + r * 0.08));
        canvas.drawPath(
            p,
            Paint()
              ..shader = const LinearGradient(colors: [Color(0xFFFFF0A8), Color(0xFFFFC21A)])
                  .createShader(Rect.fromLTWH(c.dx - r * 0.13, g.tip - r * 0.62, r * 0.26, r * 0.7)));
        for (var i = 1; i <= 3; i++) {
          final y = g.tip + r * 0.08 - i * r * 0.16;
          final w = r * 0.13 * (1 - i * 0.22);
          canvas.drawLine(Offset(c.dx - w, y + r * 0.03), Offset(c.dx + w, y - r * 0.03), _stroke(r * 0.03, const Color(0xFFE09A00)));
        }
        canvas.drawPath(p, _stroke(r * 0.03, const Color(0xFFB87800)));
      case Topper.flame:
        final at = Offset(c.dx, g.tip + r * 0.12);
        final outer = Path()
          ..moveTo(at.dx - r * 0.3, at.dy)
          ..quadraticBezierTo(at.dx - r * 0.42, at.dy - r * 0.42, at.dx - r * 0.1, at.dy - r * 0.62)
          ..quadraticBezierTo(at.dx - r * 0.08, at.dy - r * 0.4, at.dx + r * 0.04, at.dy - r * 0.36)
          ..quadraticBezierTo(at.dx + r * 0.02, at.dy - r * 0.62, at.dx + r * 0.2, at.dy - r * 0.78)
          ..quadraticBezierTo(at.dx + r * 0.46, at.dy - r * 0.4, at.dx + r * 0.3, at.dy)
          ..close();
        canvas.drawPath(
            outer,
            Paint()
              ..shader = const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xFFFF3D3D), Color(0xFFFF8A1A), Color(0xFFFFE066)])
                  .createShader(Rect.fromLTWH(at.dx - r * 0.4, at.dy - r * 0.8, r * 0.8, r * 0.8)));
        canvas.drawOval(Rect.fromCenter(center: at + Offset(r * 0.02, -r * 0.2), width: r * 0.24, height: r * 0.34), Paint()..color = const Color(0xFFFFF3B0));
    }
  }

  static void _topperFront(Canvas canvas, _Body g, AvatarLook l) {
    if (_hiddenByHat(l)) return;
    final c = g.c, r = g.r;
    final base = skinColor(l);
    final edge = _dark(base, 0.45).withValues(alpha: 0.7);
    final color = l.skin == Skin.rainbow ? const Color(0xFFB59CFF) : (l.skin.price > 0 ? _dark(base, 0.05) : base);
    final tip = Offset(c.dx, g.tip);
    switch (l.topper) {
      case Topper.curl:
        _curl(canvas, tip, r, color, edge, 1);
      case Topper.twins:
        _curl(canvas, tip + Offset(-r * 0.12, r * 0.02), r * 0.85, color, edge, -1);
        _curl(canvas, tip + Offset(r * 0.12, r * 0.02), r * 0.85, color, edge, 1);
      case Topper.sprout:
        canvas.drawLine(tip + Offset(0, r * 0.06), tip - Offset(0, r * 0.24), _stroke(r * 0.07, const Color(0xFF2E9E5B)));
        for (final side in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(c.dx + side * r * 0.16, g.tip - r * 0.3);
          canvas.rotate(side * -0.5);
          final leaf = Rect.fromCenter(center: Offset.zero, width: r * 0.36, height: r * 0.18);
          canvas.drawOval(leaf, Paint()..color = const Color(0xFF5BD67A));
          canvas.drawOval(leaf, _stroke(r * 0.03, const Color(0xFF2E9E5B)));
          canvas.restore();
        }
      case Topper.antenna:
        final ball = tip - Offset(-r * 0.12, r * 0.56);
        final stalk = Path()
          ..moveTo(tip.dx, tip.dy + r * 0.06)
          ..quadraticBezierTo(tip.dx - r * 0.06, tip.dy - r * 0.3, ball.dx, ball.dy);
        canvas.drawPath(stalk, _stroke(r * 0.06, edge));
        canvas.drawCircle(ball, r * 0.15, Paint()..color = _accent(l));
        canvas.drawCircle(ball, r * 0.15, _stroke(r * 0.035, _dark(_accent(l), 0.35)));
        canvas.drawCircle(ball + Offset(-r * 0.05, -r * 0.05), r * 0.045, Paint()..color = Colors.white);
      case Topper.bubbles:
        for (final (dx, dy, k) in const [(-0.34, -0.3, 0.12), (0.06, -0.52, 0.16), (0.4, -0.28, 0.1)]) {
          final at = Offset(c.dx + r * dx, g.tip + r * dy);
          canvas.drawCircle(at, r * k, Paint()..color = _light(base, 0.6).withValues(alpha: 0.6));
          canvas.drawCircle(at, r * k, _stroke(r * 0.03, _dark(base, 0.2)));
          canvas.drawCircle(at + Offset(-r * k * 0.35, -r * k * 0.35), r * k * 0.28, Paint()..color = Colors.white);
        }
      case _:
        break;
    }
  }

  // --- Arms ----------------------------------------------------------------

  static void _arms(Canvas canvas, _Body g, AvatarLook l, {required bool front}) {
    if (l.pose == Pose.none) return;
    final c = g.c, r = g.r;
    final base = skinColor(l);
    final color = _dark(base, 0.04);
    final edge = _dark(base, 0.45).withValues(alpha: 0.7);

    void arm(double side, Offset hand) {
      final shoulder = Offset(c.dx + side * g.rx * 0.84, c.dy + g.ry * 0.28);
      canvas.drawLine(shoulder, hand, _stroke(r * 0.27, edge));
      canvas.drawLine(shoulder, hand, _stroke(r * 0.2, color));
      canvas.drawCircle(hand, r * 0.14, Paint()..color = color);
      canvas.drawCircle(hand, r * 0.14, _stroke(r * 0.035, edge));
    }

    Offset down(double side) => Offset(c.dx + side * g.rx * 1.12, c.dy + g.ry * 0.62);
    Offset up(double side) => Offset(c.dx + side * g.rx * 1.2, c.dy - g.ry * 0.42);
    final front1 = Offset(c.dx - r * 0.28, c.dy + g.ry * 0.74);
    final front2 = Offset(c.dx + r * 0.28, c.dy + g.ry * 0.74);
    switch (l.pose) {
      case Pose.none:
        break;
      case Pose.rest:
        if (!front) {
          arm(-1, down(-1));
          arm(1, down(1));
        }
      case Pose.wave:
        if (!front) {
          arm(-1, down(-1));
        } else {
          arm(1, up(1));
          for (var i = 0; i < 2; i++) {
            final a = -0.9 + i * 0.45;
            final at = up(1) + Offset(r * 0.1, 0);
            canvas.drawArc(Rect.fromCircle(center: at, radius: r * (0.26 + i * 0.1)), a, 0.7, false, _stroke(r * 0.03, _ink.withValues(alpha: 0.35)));
          }
        }
      case Pose.cheer:
        if (front) {
          arm(-1, up(-1));
          arm(1, up(1));
        }
      case Pose.squish:
        if (front) {
          arm(-1, Offset(c.dx - g.rx * 0.66, c.dy + g.ry * 0.22));
          arm(1, Offset(c.dx + g.rx * 0.66, c.dy + g.ry * 0.22));
        }
      case Pose.bubble || Pose.heart || Pose.lolly:
        if (!front) return;
        final held = Offset(c.dx, c.dy + g.ry * 0.68);
        if (l.pose == Pose.lolly) {
          final top = Offset(c.dx + g.rx * 0.86, c.dy - g.ry * 0.12);
          canvas.drawLine(Offset(top.dx, top.dy + r * 0.2), Offset(top.dx, c.dy + g.ry * 0.62), _stroke(r * 0.06, Colors.white));
          canvas.drawCircle(top, r * 0.26, Paint()..color = const Color(0xFFFF6FA3));
          final swirl = Path()..moveTo(top.dx, top.dy);
          for (var t = 0.0; t < math.pi * 5; t += 0.25) {
            swirl.lineTo(top.dx + math.cos(t) * r * 0.017 * t, top.dy + math.sin(t) * r * 0.017 * t);
          }
          canvas.drawPath(swirl, _stroke(r * 0.05, Colors.white));
          arm(-1, down(-1));
          arm(1, Offset(top.dx, c.dy + g.ry * 0.5));
          return;
        }
        if (l.pose == Pose.bubble) {
          canvas.drawCircle(held, r * 0.3, Paint()..color = const Color(0x667FD4FF));
          canvas.drawCircle(held, r * 0.3, _stroke(r * 0.035, const Color(0xFF5AB8F0)));
          canvas.drawArc(Rect.fromCircle(center: held, radius: r * 0.2), math.pi * 1.1, 0.8, false, _stroke(r * 0.05, Colors.white));
        } else {
          canvas.drawPath(_heart(held, r * 0.3), Paint()..color = const Color(0xFFFF4D7E));
          canvas.drawPath(_heart(held, r * 0.3), _stroke(r * 0.035, const Color(0xFFC21E4F)));
          canvas.drawCircle(held + Offset(-r * 0.12, -r * 0.08), r * 0.05, Paint()..color = Colors.white.withValues(alpha: 0.8));
        }
        arm(-1, front1 + Offset(-r * 0.08, 0));
        arm(1, front2 + Offset(r * 0.08, 0));
      case Pose.wand:
        if (!front) {
          arm(-1, down(-1));
          return;
        }
        final hand = up(1);
        final starAt = hand + Offset(r * 0.18, -r * 0.42);
        canvas.drawLine(hand, starAt, _stroke(r * 0.07, const Color(0xFF7B5CFF)));
        arm(1, hand);
        canvas.drawPath(_star(starAt, r * 0.24), Paint()..color = const Color(0xFFFFD84D));
        canvas.drawPath(_star(starAt, r * 0.24), _stroke(r * 0.035, const Color(0xFFE09A00)));
        for (final (dx, dy) in const [(-0.3, -0.1), (0.3, 0.15), (0.05, -0.38)]) {
          canvas.drawPath(_star(starAt + Offset(r * dx, r * dy), r * 0.06, points: 4, dent: 0.3), Paint()..color = const Color(0xFFFFF3B0));
        }
      case Pose.hips:
        if (!front) return;
        // Elbows out, fists on the sides.
        for (final side in const [-1.0, 1.0]) {
          final shoulder = Offset(c.dx + side * g.rx * 0.9, c.dy + g.ry * 0.3);
          final elbow = Offset(c.dx + side * g.rx * 1.3, c.dy + g.ry * 0.62);
          final hand = Offset(c.dx + side * g.rx * 0.9, c.dy + g.ry * 0.82);
          final bent = Path()
            ..moveTo(shoulder.dx, shoulder.dy)
            ..lineTo(elbow.dx, elbow.dy)
            ..lineTo(hand.dx, hand.dy);
          canvas.drawPath(bent, _stroke(r * 0.27, edge));
          canvas.drawPath(bent, _stroke(r * 0.2, color));
          canvas.drawCircle(hand, r * 0.14, Paint()..color = color);
          canvas.drawCircle(hand, r * 0.14, _stroke(r * 0.035, edge));
        }
      case Pose.thumbs:
        if (!front) {
          arm(-1, down(-1));
          return;
        }
        final hand = Offset(c.dx + g.rx * 1.18, c.dy - g.ry * 0.02);
        arm(1, hand);
        // The thumb, sticking up out of the fist.
        final thumb = RRect.fromRectAndRadius(
          Rect.fromCenter(center: hand + Offset(-r * 0.02, -r * 0.17), width: r * 0.1, height: r * 0.2),
          Radius.circular(r * 0.05),
        );
        canvas.drawRRect(thumb, Paint()..color = color);
        canvas.drawRRect(thumb, _stroke(r * 0.03, edge));
        for (var i = 0; i < 3; i++) {
          final a = -1.1 + i * 0.5;
          final at = hand + Offset(math.cos(a) * r * 0.36, math.sin(a) * r * 0.36);
          canvas.drawLine(at, at + Offset(math.cos(a) * r * 0.1, math.sin(a) * r * 0.1), _stroke(r * 0.035, const Color(0xFFFFB800)));
        }
      case Pose.flower:
        if (!front) {
          arm(-1, down(-1));
          return;
        }
        // A daisy held up beside the face.
        final hand = Offset(c.dx + g.rx * 0.92, c.dy + g.ry * 0.5);
        final bloom = Offset(hand.dx + r * 0.1, c.dy - g.ry * 0.22);
        canvas.drawLine(hand + Offset(0, r * 0.12), bloom, _stroke(r * 0.06, const Color(0xFF3FAE5A)));
        canvas.drawOval(Rect.fromCenter(center: Offset(hand.dx + r * 0.13, c.dy + g.ry * 0.12), width: r * 0.18, height: r * 0.09), Paint()..color = const Color(0xFF4CC46A));
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          final petal = bloom + Offset(math.cos(a) * r * 0.13, math.sin(a) * r * 0.13);
          canvas.drawCircle(petal, r * 0.1, Paint()..color = const Color(0xFFFF8FC0));
          canvas.drawCircle(petal, r * 0.1, _stroke(r * 0.02, const Color(0xFFE0609A)));
        }
        canvas.drawCircle(bloom, r * 0.09, Paint()..color = const Color(0xFFFFD84D));
        arm(1, hand);
      case Pose.balloon:
        if (!front) {
          arm(-1, down(-1));
          return;
        }
        final hand = Offset(c.dx + g.rx * 1.14, c.dy - g.ry * 0.12);
        final ball = Offset(hand.dx + r * 0.06, c.dy - g.ry * 0.86);
        final string = Path()
          ..moveTo(hand.dx, hand.dy)
          ..quadraticBezierTo(hand.dx + r * 0.12, (hand.dy + ball.dy) / 2, ball.dx, ball.dy + r * 0.32);
        canvas.drawPath(string, _stroke(r * 0.025, _ink.withValues(alpha: 0.55)));
        final shape = Rect.fromCenter(center: ball, width: r * 0.48, height: r * 0.58);
        canvas.drawOval(
          shape,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.4, -0.5),
              colors: [Color(0xFFFFA8C8), Color(0xFFFF4D8D)],
            ).createShader(shape),
        );
        canvas.drawPath(
          Path()
            ..moveTo(ball.dx - r * 0.05, ball.dy + r * 0.33)
            ..lineTo(ball.dx + r * 0.05, ball.dy + r * 0.33)
            ..lineTo(ball.dx, ball.dy + r * 0.27)
            ..close(),
          Paint()..color = const Color(0xFFE0336F),
        );
        canvas.drawOval(Rect.fromCenter(center: ball + Offset(-r * 0.1, -r * 0.12), width: r * 0.09, height: r * 0.15), Paint()..color = Colors.white.withValues(alpha: 0.7));
        arm(1, hand);
      case Pose.gift:
        if (!front) return;
        final box = Rect.fromCenter(center: Offset(c.dx, c.dy + g.ry * 0.66), width: r * 0.6, height: r * 0.46);
        canvas.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(r * 0.06)), Paint()..color = const Color(0xFFFF5A7A));
        canvas.drawRect(Rect.fromCenter(center: box.center, width: r * 0.12, height: box.height), Paint()..color = const Color(0xFFFFD84D));
        canvas.drawRect(Rect.fromCenter(center: box.center, width: box.width, height: r * 0.1), Paint()..color = const Color(0xFFFFD84D));
        final knot = Offset(box.center.dx, box.top);
        for (final side in const [-1.0, 1.0]) {
          canvas.drawOval(Rect.fromCenter(center: knot + Offset(side * r * 0.1, -r * 0.06), width: r * 0.2, height: r * 0.13), _stroke(r * 0.05, const Color(0xFFFFC21A)));
        }
        canvas.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(r * 0.06)), _stroke(r * 0.03, const Color(0xFFC92E50)));
        arm(-1, Offset(box.left + r * 0.02, box.center.dy));
        arm(1, Offset(box.right - r * 0.02, box.center.dy));
      case Pose.candyCane:
        if (!front) {
          arm(-1, down(-1));
          return;
        }
        final hand = Offset(c.dx + g.rx * 0.9, c.dy + g.ry * 0.5);
        final top = Offset(hand.dx, c.dy - g.ry * 0.3);
        final cane = Path()
          ..moveTo(hand.dx, hand.dy + r * 0.16)
          ..lineTo(top.dx, top.dy)
          ..arcTo(Rect.fromCircle(center: top + Offset(-r * 0.13, 0), radius: r * 0.13), 0, -math.pi, false);
        canvas.drawPath(cane, _stroke(r * 0.12, const Color(0xFFC21E3A)));
        canvas.drawPath(cane, _stroke(r * 0.09, Colors.white));
        // Red stripes along the stick.
        final metric = cane.computeMetrics().first;
        for (var d = r * 0.04; d < metric.length; d += r * 0.13) {
          final seg = metric.extractPath(d, d + r * 0.055);
          canvas.drawPath(seg, _stroke(r * 0.09, const Color(0xFFE8334F))..strokeCap = StrokeCap.butt);
        }
        arm(1, hand);
    }
  }

  // --- Face --------------------------------------------------------------

  static void _cheeks(Canvas canvas, _Body g, AvatarLook l) {
    final c = g.c, r = g.r;
    final cheekY = c.dy + g.ry * 0.18;
    final cheekX = g.rx * 0.6;
    switch (l.cheeks) {
      case Cheeks.none:
        break;
      case Cheeks.blush:
        for (final side in [-1.0, 1.0]) {
          canvas.drawOval(Rect.fromCenter(center: Offset(c.dx + side * cheekX, cheekY), width: r * 0.3, height: r * 0.17),
              Paint()..color = const Color(0x80FF5C8A));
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
            canvas.drawLine(Offset(c.dx + side * g.rx * 0.55, c.dy + r * dy), Offset(c.dx + side * g.rx * 0.98, c.dy + r * (dy - 0.06)), w);
          }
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
        canvas.drawOval(Rect.fromCenter(center: Offset(c.dx - cheekX, cheekY), width: r * 0.3, height: r * 0.18), Paint()..color = const Color(0x66FF5C8A));
      case Cheeks.star:
        canvas.drawPath(_star(Offset(c.dx + cheekX, cheekY), r * 0.14), Paint()..color = const Color(0xFFFFC21A));
        canvas.drawPath(_star(Offset(c.dx + cheekX, cheekY), r * 0.14), _stroke(r * 0.025, const Color(0xFFB87800)));
      case Cheeks.bolt:
        final bolt = Path()
          ..moveTo(c.dx + g.rx * 0.62, cheekY - r * 0.2)
          ..lineTo(c.dx + g.rx * 0.5, cheekY + r * 0.02)
          ..lineTo(c.dx + g.rx * 0.6, cheekY + r * 0.02)
          ..lineTo(c.dx + g.rx * 0.52, cheekY + r * 0.2)
          ..lineTo(c.dx + g.rx * 0.74, cheekY - r * 0.04)
          ..lineTo(c.dx + g.rx * 0.64, cheekY - r * 0.04)
          ..lineTo(c.dx + g.rx * 0.74, cheekY - r * 0.2)
          ..close();
        canvas.drawPath(bolt, Paint()..color = const Color(0xFFFFD84D));
        canvas.drawPath(bolt, _stroke(r * 0.022, const Color(0xFFE09A00)));
      case Cheeks.gems:
        for (final side in [-1.0, 1.0]) {
          for (var i = 0; i < 3; i++) {
            final at = Offset(c.dx + side * (g.rx * 0.5 + r * 0.1 * i), cheekY + r * 0.03 * i);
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

  static void _eyes(Canvas canvas, _Body g, AvatarLook l, Expression expression, double ex, double ey) {
    final c = g.c, r = g.r;
    var style = l.eyes;
    if (expression == Expression.wow && {EyeStyle.happy, EyeStyle.sleepy, EyeStyle.wink, EyeStyle.cool}.contains(style)) {
      style = EyeStyle.wide;
    }
    if (expression != Expression.happy && {EyeStyle.hearts, EyeStyle.stars, EyeStyle.swirl}.contains(style)) {
      style = EyeStyle.big;
    }
    final ink = Paint()..color = l.skin == Skin.midnight || l.skin == Skin.galaxy ? const Color(0xFF141022) : _ink;
    final white = Paint()..color = Colors.white;
    final arc = _stroke(r * 0.1, ink.color);

    if (style == EyeStyle.cyclops) {
      final at = Offset(c.dx, ey);
      canvas.drawCircle(at, r * 0.32, white);
      canvas.drawCircle(at, r * 0.32, _stroke(r * 0.04, _ink));
      canvas.drawCircle(at + Offset(0, r * 0.04), r * 0.18, Paint()..color = const Color(0xFF2EC9A0));
      canvas.drawCircle(at + Offset(0, r * 0.04), r * 0.1, ink);
      canvas.drawCircle(at + Offset(-r * 0.07, -r * 0.05), r * 0.055, white);
      return;
    }
    if (style == EyeStyle.laser) {
      final band = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(c.dx, ey), width: ex * 2 + r * 0.5, height: r * 0.26), Radius.circular(r * 0.13));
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
          canvas.drawPath(_heart(at, r * 0.17), Paint()..color = const Color(0xFFFF4D7E));
          canvas.drawCircle(at + Offset(-r * 0.06, -r * 0.06), r * 0.04, white);
        case EyeStyle.stars:
          canvas.drawPath(_star(at, r * 0.2), Paint()..color = const Color(0xFFFFC21A));
          canvas.drawPath(_star(at, r * 0.2), _stroke(r * 0.03, const Color(0xFFB87800)));
        case EyeStyle.swirl:
          final spiral = Path()..moveTo(at.dx, at.dy);
          for (var t = 0.0; t < math.pi * 4; t += 0.3) {
            final d = r * 0.013 * t;
            spiral.lineTo(at.dx + math.cos(t * side) * d, at.dy + math.sin(t * side) * d);
          }
          canvas.drawPath(spiral, _stroke(r * 0.05, ink.color));
        case EyeStyle.happy:
          canvas.drawArc(Rect.fromCenter(center: at + Offset(0, r * 0.05), width: r * 0.32, height: r * 0.32), math.pi * 1.1, math.pi * 0.8, false, arc);
        case EyeStyle.sleepy:
          canvas.drawArc(Rect.fromCenter(center: at + Offset(0, -r * 0.04), width: r * 0.32, height: r * 0.22), math.pi * 0.1, math.pi * 0.8, false, arc);
        case EyeStyle.wink when side > 0:
          canvas.drawArc(Rect.fromCenter(center: at + Offset(0, r * 0.05), width: r * 0.32, height: r * 0.32), math.pi * 1.1, math.pi * 0.8, false, arc);
        case EyeStyle.cool:
          final lid = Path()
            ..moveTo(at.dx - r * 0.16, at.dy - r * 0.02)
            ..lineTo(at.dx + r * 0.16, at.dy - r * 0.02)
            ..arcToPoint(Offset(at.dx - r * 0.16, at.dy - r * 0.02), radius: Radius.circular(r * 0.16))
            ..close();
          canvas.drawPath(lid, ink);
          canvas.drawLine(at + Offset(-r * 0.21, -r * 0.03), at + Offset(r * 0.21, -r * 0.05), _stroke(r * 0.06, ink.color));
          canvas.drawCircle(at + Offset(-r * 0.04, r * 0.05), r * 0.03, white);
        case EyeStyle.wide:
          canvas.drawCircle(at, r * 0.19, white);
          canvas.drawCircle(at, r * 0.19, _stroke(r * 0.03, _ink.withValues(alpha: 0.6)));
          canvas.drawCircle(at + Offset(0, r * 0.02), r * 0.09, ink);
          canvas.drawCircle(at + Offset(-r * 0.03, -r * 0.01), r * 0.03, white);
        case EyeStyle.big || EyeStyle.anime:
          final anime = style == EyeStyle.anime;
          final w = r * (anime ? 0.29 : 0.3), h = r * (anime ? 0.42 : 0.38);
          canvas.drawOval(Rect.fromCenter(center: at, width: w, height: h), ink);
          canvas.drawOval(Rect.fromCenter(center: at + Offset(0, h * 0.2), width: w * 0.7, height: h * 0.44),
              Paint()..color = anime ? const Color(0xFFB04CFF) : const Color(0xFF4A90E2).withValues(alpha: 0.75));
          canvas.drawCircle(at + Offset(-w * 0.18, -h * 0.2), w * 0.26, white);
          canvas.drawCircle(at + Offset(w * 0.2, h * 0.18), w * 0.1, white);
          if (anime) canvas.drawPath(_star(at + Offset(w * 0.12, -h * 0.02), w * 0.14, points: 4, dent: 0.3), white);
        case _:
          // Dots (and the open eye of a wink), with lashes if chosen.
          final w = r * 0.2, h = expression == Expression.wow ? r * 0.32 : r * 0.27;
          canvas.drawOval(Rect.fromCenter(center: at, width: w, height: h), ink);
          canvas.drawCircle(at + Offset(-w * 0.18, -h * 0.2), w * 0.24, white);
          if (style == EyeStyle.lashes) {
            final lash = _stroke(r * 0.035, ink.color);
            for (var i = 0; i < 3; i++) {
              final a = -math.pi / 2 + side * (0.35 + i * 0.35);
              canvas.drawLine(at + Offset(math.cos(a) * w * 0.5, math.sin(a) * h * 0.5), at + Offset(math.cos(a) * w * 0.95, math.sin(a) * h * 0.85), lash);
            }
          }
      }
    }
  }

  static void _brows(Canvas canvas, _Body g, AvatarLook l, Expression expression, double ex, double ey) {
    var style = l.brows;
    if (expression == Expression.sad) style = Brows.worried;
    if (style == Brows.none || l.eyes == EyeStyle.laser) return;
    final c = g.c, r = g.r;
    final color = _dark(skinColor(l), 0.6);
    final y = ey - r * (l.eyes == EyeStyle.cyclops ? 0.44 : 0.3);
    final thick = style == Brows.thick || style == Brows.uni;
    final pen = _stroke(r * (thick ? 0.1 : 0.06), color);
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

  static void _mouth(Canvas canvas, _Body g, AvatarLook l, Expression expression) {
    final c = g.c, r = g.r;
    final at = Offset(c.dx, c.dy + g.ry * 0.3);
    final ink = _ink;
    final inside = Paint()..color = const Color(0xFF7A2E3E);
    final tongue = Paint()..color = const Color(0xFFFF7B95);
    final white = Paint()..color = Colors.white;
    final pen = _stroke(r * 0.07, ink);
    if (expression == Expression.sad) {
      canvas.drawArc(Rect.fromCenter(center: at + Offset(0, r * 0.12), width: r * 0.34, height: r * 0.22), math.pi * 1.15, math.pi * 0.7, false, pen);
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
        canvas.drawArc(Rect.fromCenter(center: at + Offset(0, -r * 0.06), width: r * 0.36, height: r * 0.26), math.pi * 0.15, math.pi * 0.7, false, pen);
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
        canvas.drawArc(Rect.fromCenter(center: at + Offset(0, -r * 0.06), width: r * 0.36, height: r * 0.26), math.pi * 0.15, math.pi * 0.7, false, pen);
        final t = RRect.fromRectAndCorners(Rect.fromLTWH(at.dx - r * 0.02, at.dy + r * 0.04, r * 0.16, r * 0.17),
            bottomLeft: Radius.circular(r * 0.08), bottomRight: Radius.circular(r * 0.08));
        canvas.drawRRect(t, tongue);
        canvas.drawLine(Offset(at.dx + r * 0.06, at.dy + r * 0.06), Offset(at.dx + r * 0.06, at.dy + r * 0.13), _stroke(r * 0.02, const Color(0xFFD94F6A)));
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
                _tri(Offset(at.dx + side * r * 0.14, at.dy - r * 0.03), Offset(at.dx + side * r * 0.04, at.dy - r * 0.03), Offset(at.dx + side * r * 0.09, at.dy + r * 0.1)),
                white);
          }
        }
        if (l.mouth == Mouth.braces) {
          canvas.drawLine(Offset(at.dx - w * 0.9, at.dy - r * 0.01), Offset(at.dx + w * 0.9, at.dy - r * 0.01), _stroke(r * 0.025, const Color(0xFF9AA4B8)));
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

/// A player's Blop in a circle, [size] wide.
class AvatarFace extends StatelessWidget {
  const AvatarFace({super.key, required this.look, required this.size, this.expression = Expression.happy});
  final AvatarLook look;
  final double size;
  final Expression expression;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: AvatarPainter(look, expression: expression));
}
