/// What fills the screen when you win a level or beat your best, bought
/// with coins. Confetti is free and the default.
enum Celebration {
  confetti('Confetti', 0),
  hearts('Heart shower', 250),
  stars('Star shower', 250),
  balloons('Balloons', 300),
  snow('Snowstorm', 350),
  fireworks('Fireworks', 400),
  gems('Gem rain', 500),
  rainbow('Rainbow party', 700);

  const Celebration(this.label, this.price);
  final String label;
  final int price;

  bool get free => price == 0;
  String get id => 'party.$name';

  static Celebration byName(String? name) => values.where((c) => c.name == name).firstOrNull ?? confetti;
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
