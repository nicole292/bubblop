import 'dart:ui';

/// Helps bought with coins in the shop and kept until used. Each one is
/// used from the power-up bar under the board while playing.
enum PowerUp {
  /// A bomb ready to drop, even before the bomb meter is full.
  bomb('Bomb', 'Blast a 3×3 square wherever you drop it', 50, Color(0xFFFF8A1A)),

  /// Pops every ball of the next ball's colour at once.
  rainbow('Rainbow pop', 'Pop every ball of your next colour at once', 80, Color(0xFFB04CFF)),

  /// No rising rows for a few drops.
  freeze('Freeze', 'No new rows for the next $freezeDrops drops', 40, Color(0xFF2EB8F0)),

  /// More drops on a level with a drop limit.
  drops('+$extraDrops drops', '$extraDrops more drops on a level with a drop limit', 30, Color(0xFF3D7BFF)),

  /// Pops every ball in the bottom row.
  lightning('Lightning', 'Pop every ball in the bottom row', 60, Color(0xFFFFB020)),

  /// Swaps the next ball with the one after it.
  swap('Swap', 'Swap your next ball with the one after it', 25, Color(0xFF14B8A6)),

  /// Starts Fever right away.
  fever('Fever boost', 'Start Fever now: double points for $feverDrops drops', 45, Color(0xFFFF4D6D));

  const PowerUp(this.label, this.about, this.price, this.color);

  final String label;
  final String about;
  final int price;
  final Color color;

  static const freezeDrops = 5;
  static const feverDrops = 6;
  static const extraDrops = 5;

  /// The most of one power-up you can carry.
  static const maxStock = 99;
}

/// A pack of power-ups for less than buying them one by one.
class Bundle {
  const Bundle(this.name, this.items, this.price);
  final String name;
  final Map<PowerUp, int> items;
  final int price;

  /// What the items would cost one by one.
  int get fullPrice => items.entries.fold(0, (sum, e) => sum + e.key.price * e.value);
  int get saving => fullPrice - price;

  static const all = [
    Bundle('Starter pack', {PowerUp.bomb: 3, PowerUp.rainbow: 2}, 240),
    Bundle('Helper pack', {PowerUp.swap: 4, PowerUp.freeze: 3, PowerUp.drops: 2}, 190),
    Bundle('Mega pack', {PowerUp.bomb: 5, PowerUp.rainbow: 3, PowerUp.lightning: 3, PowerUp.fever: 2}, 600),
  ];
}
