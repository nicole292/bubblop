/// A frame around your picture on the leaderboard, bought with coins.
enum NameFrame {
  hearts('Hearts', 250),
  flowers('Flowers', 300),
  gold('Gold', 300),
  candy('Candy', 350),
  ice('Ice', 400),
  stars('Stars', 400),
  fire('Fire', 450),
  neon('Neon', 500),
  rainbow('Rainbow', 600),
  crown('Royal', 900);

  const NameFrame(this.label, this.price);
  final String label;
  final int price;

  String get id => 'frame.$name';

  static NameFrame? byName(String? name) => values.where((f) => f.name == name).firstOrNull;
}
