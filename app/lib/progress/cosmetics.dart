import 'dart:ui';

enum CosmeticKind { balls, shape, sky }

/// The outline of every piece on the board. Colour still tells pieces apart;
/// the shape is purely decorative and the same for all five colours. The
/// first five are drawn as outlines (render/piece_shapes.dart); the rest are
/// 3D pieces rendered in Blender (tools/blender/, render/piece_art.dart).
enum PieceShape {
  ball,
  jelly,
  heart,
  star,
  flower,
  kitty,
  bunny,
  bear,
  frog,
  donut,
  cupcake,
  macaron,
  planet,
  gem,
  moon,
  strawberry,
  apple,
  cherry,
  // Character pieces: a shaded ball with an animal's ears and face drawn
  // on (render/character_pieces.dart), like the characters players build.
  puppy,
  chick,
  panda,
  piggy,
  fox,
  penguin,
  koala,
  owl,
  ghost,
  alien,
  robot,
  dino,
  dragon,
  unicorn;

  /// Drawn from Blender layers in assets/pieces/ rather than an outline.
  bool get isArt => index > PieceShape.flower.index && index <= PieceShape.cherry.index;

  /// A ball dressed as one of the characters.
  bool get isCharacter => index > PieceShape.cherry.index;

  /// The colours and sky that suit this shape, used whenever it is chosen,
  /// or null for the plain ball (Classic colours, Day sky). Each set's five
  /// colours stay easy to tell apart (test/cosmetics_test.dart).
  ShapeTheme? get theme => switch (this) {
        ball => null,
        jelly => ShapeThemes.gummy,
        heart => ShapeThemes.valentine,
        star => ShapeThemes.starlight,
        flower => ShapeThemes.garden,
        kitty || bunny || bear || frog => ShapeThemes.cozy,
        donut || cupcake || macaron => ShapeThemes.sweet,
        planet || gem || moon => ShapeThemes.cosmic,
        strawberry || apple || cherry => ShapeThemes.orchard,
        puppy => ShapeThemes.puppy,
        chick => ShapeThemes.chick,
        panda => ShapeThemes.panda,
        piggy => ShapeThemes.piggy,
        fox => ShapeThemes.fox,
        penguin => ShapeThemes.penguin,
        koala => ShapeThemes.koala,
        owl => ShapeThemes.owl,
        ghost => ShapeThemes.ghost,
        alien => ShapeThemes.alien,
        robot => ShapeThemes.robot,
        dino => ShapeThemes.dino,
        dragon => ShapeThemes.dragon,
        unicorn => ShapeThemes.unicorn,
      };

  /// The colour the shape is shown in on its own (the Shapes screen and the
  /// home icon): one that suits it, not a ball colour.
  Color get signature => switch (this) {
        ball => const Color(0xFF5AB8FF),
        jelly => const Color(0xFF4FD1A5),
        heart => const Color(0xFFFF6FA5),
        star => const Color(0xFFFFC93C),
        flower => const Color(0xFFB98BFF),
        kitty => const Color(0xFFFFA24C),
        bunny => const Color(0xFFF59BD0),
        bear => const Color(0xFFC98A5A),
        frog => const Color(0xFF62C95C),
        donut => const Color(0xFFFF8FB8),
        cupcake => const Color(0xFFB59CFF),
        macaron => const Color(0xFF7FDCC4),
        planet => const Color(0xFF8C6CFF),
        gem => const Color(0xFF4CD6F0),
        moon => const Color(0xFFFFD970),
        strawberry => const Color(0xFFFF4D6A),
        apple => const Color(0xFF7ED957),
        cherry => const Color(0xFFE8344E),
        puppy => const Color(0xFFD9A066),
        chick => const Color(0xFFFFD84D),
        panda => const Color(0xFF5C6378),
        piggy => const Color(0xFFFFA9C0),
        fox => const Color(0xFFFF8A3D),
        penguin => const Color(0xFF34405E),
        koala => const Color(0xFFA9B2C3),
        owl => const Color(0xFF9C6B4A),
        ghost => const Color(0xFFB9A8FF),
        alien => const Color(0xFF8BE35A),
        robot => const Color(0xFF9AA8C0),
        dino => const Color(0xFF4FC7B0),
        dragon => const Color(0xFFE8475A),
        unicorn => const Color(0xFFFF9FD0),
      };
}

/// A shape's own look: five ball colours (in colour-index order) and a sky
/// (top, middle, bottom), so the whole game matches the chosen shape.
class ShapeTheme {
  const ShapeTheme(this.name, this.balls, this.sky);
  final String name;
  final List<Color> balls;
  final List<Color> sky;
}

abstract final class ShapeThemes {
  static const gummy = ShapeTheme('Gummy',
      [Color(0xFFFF3B5C), Color(0xFFFFB000), Color(0xFF7ED321), Color(0xFF00B8D9), Color(0xFF9D4EDD)],
      [Color(0xFF5FD9C4), Color(0xFF6FB8FF), Color(0xFFA98BFF)]);
  static const valentine = ShapeTheme('Valentine',
      [Color(0xFFE8174A), Color(0xFFFF8FB1), Color(0xFFFFC94D), Color(0xFF3DC9A8), Color(0xFF8A4FFF)],
      [Color(0xFFFF9EC4), Color(0xFFFF8FB0), Color(0xFFC49CFF)]);
  static const starlight = ShapeTheme('Starlight',
      [Color(0xFFFFD23F), Color(0xFFFF6A3D), Color(0xFFF2559B), Color(0xFF3FA9F5), Color(0xFF2EC9A0)],
      [Color(0xFF6C8CFF), Color(0xFF8F7BFF), Color(0xFFB57BFF)]);
  static const garden = ShapeTheme('Garden',
      [Color(0xFFE63946), Color(0xFFFFC300), Color(0xFF6BBF45), Color(0xFF3D6BFF), Color(0xFFFF7FD0)],
      [Color(0xFF7ED8A0), Color(0xFF8FCBFF), Color(0xFFF0A3CB)]);
  static const cozy = ShapeTheme('Cozy',
      [Color(0xFFFF8A3D), Color(0xFFF781B4), Color(0xFF8CD867), Color(0xFF4FA8F0), Color(0xFF8A5CD6)],
      [Color(0xFFFFBE85), Color(0xFFFFA9BE), Color(0xFFC2A3FF)]);
  static const sweet = ShapeTheme('Sweet shop',
      [Color(0xFFFF6FA0), Color(0xFFA8652F), Color(0xFFFFD966), Color(0xFF5FD6B8), Color(0xFFA98BFF)],
      [Color(0xFFFFADCF), Color(0xFFF2B0EA), Color(0xFFB3A3FF)]);
  static const cosmic = ShapeTheme('Cosmic',
      [Color(0xFF6F55FF), Color(0xFFFF4FA0), Color(0xFF33D1E0), Color(0xFFFFA233), Color(0xFF9BE15D)],
      [Color(0xFF6A7DF0), Color(0xFF8B6CF0), Color(0xFFBE6CE6)]);
  static const orchard = ShapeTheme('Orchard',
      [Color(0xFFE5243B), Color(0xFFFF8C1A), Color(0xFFFFEE58), Color(0xFF5CB83E), Color(0xFF7B3FA0)],
      [Color(0xFF86CC66), Color(0xFFFFC766), Color(0xFFFF9A76)]);

  // One for every character piece.
  static const puppy = ShapeTheme('Puppy park',
      [Color(0xFF2F8FE8), Color(0xFF59C36A), Color(0xFFFF6B4A), Color(0xFFC25AD6), Color(0xFFFFC93C)],
      [Color(0xFF8FD6A8), Color(0xFF8CCBF2), Color(0xFFC2ADF2)]);
  static const chick = ShapeTheme('Sunny',
      [Color(0xFFF2B600), Color(0xFF2FBFBF), Color(0xFF6C7CF0), Color(0xFFC93C9A), Color(0xFFFF7A59)],
      [Color(0xFFFFC24F), Color(0xFFFFB89A), Color(0xFFF59EC4)]);
  static const panda = ShapeTheme('Bamboo',
      [Color(0xFF3A86FF), Color(0xFFF7A72B), Color(0xFFB84CD6), Color(0xFF2FB36A), Color(0xFFE84855)],
      [Color(0xFF8FD4AE), Color(0xFFA6D9BE), Color(0xFFC4B2EC)]);
  static const piggy = ShapeTheme('Strawberry milk',
      [Color(0xFF7CCF57), Color(0xFF8F6BFF), Color(0xFFFF9F43), Color(0xFFFF6FA5), Color(0xFF3FBFDB)],
      [Color(0xFFFFA8C8), Color(0xFFFF9DBB), Color(0xFFC99EFF)]);
  static const fox = ShapeTheme('Autumn',
      [Color(0xFF3FA37A), Color(0xFF5B7BE0), Color(0xFFC7245E), Color(0xFFEBC63D), Color(0xFFFF7A1A)],
      [Color(0xFFFFAA6A), Color(0xFFFF9476), Color(0xFFE393BC)]);
  static const penguin = ShapeTheme('Arctic',
      [Color(0xFFE8344E), Color(0xFF7C5CFF), Color(0xFF2E8FE0), Color(0xFF4FD6E8), Color(0xFFFFB020)],
      [Color(0xFF78BFF0), Color(0xFF95D0F2), Color(0xFFA9B8F2)]);
  static const koala = ShapeTheme('Eucalyptus',
      [Color(0xFFF28A6E), Color(0xFF5FB884), Color(0xFFE07AC8), Color(0xFFE8B840), Color(0xFF3570C9)],
      [Color(0xFF9ED2B8), Color(0xFFAAC8E6), Color(0xFFC2AEE6)]);
  static const owl = ShapeTheme('Night owl',
      [Color(0xFF3EC4BB), Color(0xFFFFC93C), Color(0xFF9B6BFF), Color(0xFFFF6B6B), Color(0xFF7ED957)],
      [Color(0xFF6A7DD8), Color(0xFF7E6AD0), Color(0xFFA07AD8)]);
  static const ghost = ShapeTheme('Spooky',
      [Color(0xFF35C2E3), Color(0xFFFF4FA0), Color(0xFF6ED652), Color(0xFF9B59F6), Color(0xFFFF8C1A)],
      [Color(0xFF9C86E8), Color(0xFFB08AE0), Color(0xFF7FA0E8)]);
  static const alien = ShapeTheme('Outer space',
      [Color(0xFF7A5CFF), Color(0xFF25CCD8), Color(0xFF52DE52), Color(0xFFFFB028), Color(0xFFFF4FD8)],
      [Color(0xFF6FC7B8), Color(0xFF7FA8F0), Color(0xFFA98BF0)]);
  static const robot = ShapeTheme('Circuit',
      [Color(0xFF6E7BFF), Color(0xFFF5C82F), Color(0xFF35D490), Color(0xFFFF5A5F), Color(0xFF00AED1)],
      [Color(0xFF8FB3E0), Color(0xFF9AC2E6), Color(0xFFABB4EE)]);
  static const dino = ShapeTheme('Jurassic',
      [Color(0xFFC2459E), Color(0xFF2B9FD9), Color(0xFFFF7A2F), Color(0xFFF2CC24), Color(0xFF2FA84F)],
      [Color(0xFF86CC86), Color(0xFFACD486), Color(0xFFEBBE78)]);
  static const dragon = ShapeTheme('Dragon fire',
      [Color(0xFF27BF9C), Color(0xFFF5C33A), Color(0xFFE8343F), Color(0xFFE05FD0), Color(0xFF4A55E8)],
      [Color(0xFFFF9A76), Color(0xFFF07FA0), Color(0xFFC27FDE)]);
  static const unicorn = ShapeTheme('Magic',
      [Color(0xFFC46BFF), Color(0xFFFF6FB0), Color(0xFFF5B83D), Color(0xFF6FA8FF), Color(0xFF52D6A6)],
      [Color(0xFFFFADD6), Color(0xFFD4ABFF), Color(0xFFA2C4FF)]);

  /// The winter event's look (December): festive balls on an icy sky.
  static const winter = ShapeTheme('Winter',
      [Color(0xFF2FA84F), Color(0xFFE5243B), Color(0xFF4FB6F0), Color(0xFFFFC43D), Color(0xFF8A5CD6)],
      [Color(0xFF5FB3F2), Color(0xFF86C6F5), Color(0xFFA9D6F7)]);

  static const all = [
    gummy, valentine, starlight, garden, cozy, sweet, cosmic, orchard, winter,
    puppy, chick, panda, piggy, fox, penguin, koala, owl, ghost, alien, robot, dino, dragon, unicorn,
  ];
}

/// The surface of a ball set, painted over every ball so sets differ in
/// more than colour (render/orb_material.dart, paintFinish).
enum Finish {
  /// Plain candy gloss.
  gloss,

  /// Soft, with a dusting of sugar sparkles.
  sugar,

  /// Fresh fruit: a few dewdrops.
  dew,

  /// Pearly: a shimmer that shifts from pink to aqua.
  pearl,

  /// Glowing: a bright rim and an inner light.
  glow,

  /// Starry: tiny stars and a nebula swirl inside.
  cosmic,
}

/// How a cosmetic is obtained: free from the start, from a level's special
/// gift, or with coins.
sealed class Unlock {
  const Unlock();
}

class FreeUnlock extends Unlock {
  const FreeUnlock();
}

class GiftUnlock extends Unlock {
  const GiftUnlock(this.level);
  final int level;
}

class CoinUnlock extends Unlock {
  const CoinUnlock(this.price);
  final int price;
}

/// A ball colour set (5 colours, in colour-index order), a piece shape
/// ([shape], no colours) or a sky (top, middle, bottom of the background
/// gradient). Purely decorative.
class Cosmetic {
  const Cosmetic(this.id, this.kind, this.name, this.colors, this.unlock,
      {this.shape = PieceShape.ball, this.finish = Finish.gloss, this.family});

  final String id;
  final CosmeticKind kind;
  final String name;
  final List<Color> colors;
  final Unlock unlock;
  final PieceShape shape;

  /// A ball set's surface.
  final Finish finish;

  /// The group a shape is listed under in the Style screen ("Animals").
  final String? family;
}

/// Everything a player can collect. Shapes change only the piece outline
/// (or, for the 3D families, the whole piece), never the colours. Each ball set has its own theme rather than another
/// rainbow (Candy with chocolate, Fruit with orange and blueberry, Ocean
/// with coral, sand and anemone pink, Neon electric, Galaxy with nebula
/// magenta and sunset orange), each with its own [Finish], so the sets look
/// clearly different, while the
/// five colours within a set stay far apart in hue and brightness, because
/// colour is the only cue on a ball, and stand out on both the light and the
/// dark board (test/cosmetics_test.dart measures all three). Skies stay light
/// enough for the white board card and white text.
abstract final class Cosmetics {
  static const classic = Cosmetic('balls.classic', CosmeticKind.balls, 'Classic', [
    Color(0xFFFF4757),
    Color(0xFFFFC312),
    Color(0xFF2ED573),
    Color(0xFF1E90FF),
    Color(0xFF9B59F6),
  ], FreeUnlock(), finish: Finish.gloss);






  /// Items no longer in the game, with the coins they cost: owners get them
  /// back (gift items cost nothing). Only Classic balls and the Day sky are
  /// left; the Style screen is about shapes.
  static const retired = [
    ('balls.jewel', 250),
    ('balls.candy', 0),
    ('balls.fruit', 200),
    ('balls.ocean', 300),
    ('balls.neon', 400),
    ('balls.galaxy', 500),
    ('sky.mint', 200),
    ('sky.sunset', 0),
    ('sky.twilight', 0),
  ];

  static const bubbles = Cosmetic(
    'shape.bubbles',
    CosmeticKind.shape,
    'Bubbles',
    [],
    FreeUnlock(),
    shape: PieceShape.ball,
  );
  static const jelly = Cosmetic(
    'shape.jelly',
    CosmeticKind.shape,
    'Jelly',
    [],
    CoinUnlock(150),
    shape: PieceShape.jelly,
  );
  static const hearts = Cosmetic(
    'shape.hearts',
    CosmeticKind.shape,
    'Hearts',
    [],
    CoinUnlock(250),
    shape: PieceShape.heart,
  );
  static const stars = Cosmetic(
    'shape.stars',
    CosmeticKind.shape,
    'Stars',
    [],
    CoinUnlock(300),
    shape: PieceShape.star,
  );
  static const flowers = Cosmetic(
    'shape.flowers',
    CosmeticKind.shape,
    'Flowers',
    [],
    CoinUnlock(350),
    shape: PieceShape.flower,
  );

  // 3D pieces, rendered in Blender. Each family has a cheaper and a
  // fancier piece, so there is always something new to save up for.
  static const kitties = Cosmetic('shape.kitty', CosmeticKind.shape, 'Kitties', [], GiftUnlock(10),
      shape: PieceShape.kitty, family: 'Animals');
  static const bunnies = Cosmetic('shape.bunny', CosmeticKind.shape, 'Bunnies', [], CoinUnlock(400),
      shape: PieceShape.bunny, family: 'Animals');
  static const bears = Cosmetic('shape.bear', CosmeticKind.shape, 'Bears', [], CoinUnlock(450),
      shape: PieceShape.bear, family: 'Animals');
  static const frogs = Cosmetic('shape.frog', CosmeticKind.shape, 'Frogs', [], CoinUnlock(450),
      shape: PieceShape.frog, family: 'Animals');
  static const donuts = Cosmetic('shape.donut', CosmeticKind.shape, 'Donuts', [], GiftUnlock(20),
      shape: PieceShape.donut, family: 'Treats');
  static const cupcakes = Cosmetic('shape.cupcake', CosmeticKind.shape, 'Cupcakes', [], CoinUnlock(550),
      shape: PieceShape.cupcake, family: 'Treats');
  static const macarons = Cosmetic('shape.macaron', CosmeticKind.shape, 'Macarons', [], CoinUnlock(500),
      shape: PieceShape.macaron, family: 'Treats');
  static const planets = Cosmetic('shape.planet', CosmeticKind.shape, 'Planets', [], GiftUnlock(30),
      shape: PieceShape.planet, family: 'Space');
  static const gems = Cosmetic('shape.gem', CosmeticKind.shape, 'Gems', [], CoinUnlock(750),
      shape: PieceShape.gem, family: 'Space');
  static const moons = Cosmetic('shape.moon', CosmeticKind.shape, 'Moons', [], CoinUnlock(600),
      shape: PieceShape.moon, family: 'Space');
  static const strawberries = Cosmetic('shape.strawberry', CosmeticKind.shape, 'Strawberries', [], CoinUnlock(450),
      shape: PieceShape.strawberry, family: 'Fruits');
  static const apples = Cosmetic('shape.apple', CosmeticKind.shape, 'Apples', [], CoinUnlock(400),
      shape: PieceShape.apple, family: 'Fruits');
  static const cherries = Cosmetic('shape.cherry', CosmeticKind.shape, 'Cherries', [], GiftUnlock(40),
      shape: PieceShape.cherry, family: 'Fruits');

  // Character pieces: the build-a-character animals as balls, each with
  // its own colours and sky.
  static const puppyShape = Cosmetic('shape.puppy', CosmeticKind.shape, 'Puppies', [], CoinUnlock(300),
      shape: PieceShape.puppy, family: 'Characters');
  static const chickShape = Cosmetic('shape.chick', CosmeticKind.shape, 'Chicks', [], CoinUnlock(300),
      shape: PieceShape.chick, family: 'Characters');
  static const pandaShape = Cosmetic('shape.panda', CosmeticKind.shape, 'Pandas', [], CoinUnlock(400),
      shape: PieceShape.panda, family: 'Characters');
  static const piggyShape = Cosmetic('shape.piggy', CosmeticKind.shape, 'Piggies', [], CoinUnlock(350),
      shape: PieceShape.piggy, family: 'Characters');
  static const foxShape = Cosmetic('shape.fox', CosmeticKind.shape, 'Foxes', [], CoinUnlock(400),
      shape: PieceShape.fox, family: 'Characters');
  static const penguinShape = Cosmetic('shape.penguin', CosmeticKind.shape, 'Penguins', [], CoinUnlock(400),
      shape: PieceShape.penguin, family: 'Characters');
  static const koalaShape = Cosmetic('shape.koala', CosmeticKind.shape, 'Koalas', [], CoinUnlock(450),
      shape: PieceShape.koala, family: 'Characters');
  static const owlShape = Cosmetic('shape.owl', CosmeticKind.shape, 'Owls', [], CoinUnlock(450),
      shape: PieceShape.owl, family: 'Characters');
  static const ghostShape = Cosmetic('shape.ghost', CosmeticKind.shape, 'Ghosts', [], CoinUnlock(500),
      shape: PieceShape.ghost, family: 'Characters');
  static const alienShape = Cosmetic('shape.alien', CosmeticKind.shape, 'Aliens', [], CoinUnlock(550),
      shape: PieceShape.alien, family: 'Characters');
  static const robotShape = Cosmetic('shape.robot', CosmeticKind.shape, 'Robots', [], CoinUnlock(550),
      shape: PieceShape.robot, family: 'Characters');
  static const dinoShape = Cosmetic('shape.dino', CosmeticKind.shape, 'Dinos', [], CoinUnlock(600),
      shape: PieceShape.dino, family: 'Characters');
  static const dragonShape = Cosmetic('shape.dragon', CosmeticKind.shape, 'Dragons', [], CoinUnlock(750),
      shape: PieceShape.dragon, family: 'Characters');
  static const unicornShape = Cosmetic('shape.unicorn', CosmeticKind.shape, 'Unicorns', [], CoinUnlock(800),
      shape: PieceShape.unicorn, family: 'Characters');

  static const day = Cosmetic('sky.day', CosmeticKind.sky, 'Day', [
    Color(0xFF5CC8FF),
    Color(0xFF7FA8FF),
    Color(0xFFA98BFF),
  ], FreeUnlock());




  static const all = [
    classic, //
    bubbles, jelly, hearts, stars, flowers,
    kitties, bunnies, bears, frogs,
    donuts, cupcakes, macarons,
    planets, gems, moons,
    strawberries, apples, cherries,
    puppyShape, chickShape, pandaShape, piggyShape, foxShape, penguinShape, koalaShape, owlShape, ghostShape, alienShape, robotShape, dinoShape, dragonShape, unicornShape,
    day,
  ];

  static const defaultBalls = classic;
  static const defaultShape = bubbles;
  static const defaultSky = day;

  static List<Cosmetic> ofKind(CosmeticKind kind) => [
    for (final c in all)
      if (c.kind == kind) c,
  ];

  static Cosmetic? byId(String id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return null;
  }
}
