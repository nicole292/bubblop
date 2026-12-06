import '../render/effects.dart' show BitGlyph;

/// What popped balls burst into, bought with coins. When none is chosen the
/// shape's own bits are used (render/piece_shapes.dart, popGlyph).
enum PopFx {
  hearts('Hearts', BitGlyph.heart, 250),
  stars('Stars', BitGlyph.star, 250),
  leaves('Leaves', BitGlyph.leaf, 300),
  petals('Petals', BitGlyph.petal, 300),
  cubes('Jelly cubes', BitGlyph.cube, 300),
  snow('Snowflakes', BitGlyph.snowflake, 350),
  paws('Paw prints', BitGlyph.paw, 400),
  sprinkles('Sprinkles', BitGlyph.sprinkle, 400),
  gems('Gems', BitGlyph.diamond, 500);

  const PopFx(this.label, this.glyph, this.price);
  final String label;
  final BitGlyph glyph;
  final int price;

  String get id => 'pop.$name';

  static PopFx? byName(String? name) => values.where((p) => p.name == name).firstOrNull;
}

/// A frame around your picture on the leaderboard, bought with coins.
enum NameFrame {
  gold('Gold', 300),
  ice('Ice', 350),
  fire('Fire', 400),
  candy('Candy', 400),
  rainbow('Rainbow', 600),
  crown('Crown', 900);

  const NameFrame(this.label, this.price);
  final String label;
  final int price;

  String get id => 'frame.$name';

  static NameFrame? byName(String? name) => values.where((f) => f.name == name).firstOrNull;
}
