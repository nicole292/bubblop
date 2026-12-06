import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../progress/cosmetics.dart';
import '../progress/extras.dart';
import '../progress/progress.dart';
import '../online/online.dart';
import '../render/effects.dart' show BitGlyph;
import '../render/piece_shapes.dart' show popGlyph;
import '../services/settings.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'characters.dart';
import 'glass.dart';
import 'swatches.dart';
import 'type.dart';

/// The collection: light or dark theme, ball sets, shapes and skies. Owned items can be used with a tap;
/// coin items unlock with coins; gift items come from the level gifts.
/// Everything here is decorative.
class StyleScreen extends StatelessWidget {
  const StyleScreen({
    super.key,
    required this.progress,
    required this.settings,
    this.online,
    required this.onBack,
    required this.onTap,
    required this.onBought,
    required this.onDeny,
  });

  final Progress progress;
  final Settings settings;

  /// For the characters: which one you are. Null hides that section.
  final Online? online;
  final VoidCallback onBack;
  final VoidCallback onTap;
  final VoidCallback onBought;
  final VoidCallback onDeny;

  @override
  Widget build(BuildContext context) {
    return SkyGradient(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  GlassBackButton(onPressed: onBack),
                  Expanded(
                    child: Text(
                      'Shapes',
                      textAlign: TextAlign.center,
                      style: PopType.of(26, 1000, color: Colors.white),
                    ),
                  ),
                  CoinChip(coins: progress.coins),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 455),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      _lookCard(),
                      const SizedBox(height: 14),
                      _section('Shapes'),
                      _shapeCard(context),
                      if (online != null) ...[
                        _section('Characters', 'Who you are'),
                        _characterCard(context, online!),
                      ],
                      _section('Celebrations', 'When you win'),
                      _partyCard(context),
                      _section('Frames', 'Around your picture on Ranks'),
                      _frameCard(context),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, [String? note]) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(title, style: PopType.of(20, 1000, color: Colors.white)),
            if (note != null) ...[
              const SizedBox(width: 8),
              Flexible(child: Text(note, style: PopType.of(13, 800, color: const Color(0xD9FFFFFF)))),
            ],
          ],
        ),
      );

  Widget _card(Widget Function(double tile) tiles) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Palette.edge, width: 1.2),
          boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final perRow = box.maxWidth >= 340 ? 4 : 3;
            return tiles((box.maxWidth - 8 * (perRow - 1)) / perRow);
          },
        ),
      );

  /// A shop tile: a picture, a name, and Use / a price / a tick.
  Widget _tile({
    required double width,
    required Widget picture,
    required String name,
    required bool owned,
    required bool inUse,
    int? price,
    required VoidCallback onTap,
  }) {
    final status = inUse
        ? Icon(Icons.check_circle_rounded, size: 18, color: Palette.success)
        : owned
            ? Text('Use', style: PopType.of(12, 900, color: Palette.accent))
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CoinIcon(size: 14),
                  const SizedBox(width: 3),
                  Text('$price',
                      style: PopType.of(12, 900,
                          color: progress.coins >= (price ?? 0) ? Palette.ink : Palette.inkSoft, numbers: true)),
                ],
              );
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: inUse ? Palette.success : Colors.transparent, width: 2.5),
        ),
        child: Column(
          children: [
            SizedBox(height: width * 0.5, child: Center(child: Opacity(opacity: owned ? 1 : 0.8, child: picture))),
            const SizedBox(height: 6),
            FittedBox(fit: BoxFit.scaleDown, child: Text(name, maxLines: 1, style: PopType.of(13, 900))),
            const SizedBox(height: 3),
            SizedBox(height: 18, child: Center(child: status)),
          ],
        ),
      ),
    );
  }

  Widget _characterCard(BuildContext context, Online online) => ListenableBuilder(
        listenable: online,
        builder: (context, _) => _card(
          (tile) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in Character.values)
                _tile(
                  width: tile,
                  picture: CharacterFace(character: c, size: tile * 0.62),
                  name: c.label,
                  owned: c.free || progress.ownsItem(c.id),
                  inUse: online.avatar == c.name,
                  price: c.price,
                  onTap: () => _buyOrUse(
                    context,
                    name: c.label,
                    owned: c.free || progress.ownsItem(c.id),
                    price: c.price,
                    preview: CharacterFace(character: c, size: 90, expression: Expression.wow),
                    perk: 'Be the ${c.label.toLowerCase()} on Ranks and the level map!',
                    use: () => online.setAvatar(c.name),
                    buy: () {
                      if (!progress.buyItem(c.id, c.price)) return false;
                      online.setAvatar(c.name);
                      return true;
                    },
                  ),
                ),
            ],
          ),
        ),
      );

  Widget _partyCard(BuildContext context) => _card(
        (tile) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in Celebration.values)
              _tile(
                width: tile,
                picture: PartyPicture(party: c, size: tile * 0.55),
                name: c.label,
                owned: progress.ownsParty(c),
                inUse: progress.party == c,
                price: c.price,
                onTap: () => _buyOrUse(
                  context,
                  name: c.label,
                  owned: progress.ownsParty(c),
                  price: c.price,
                  preview: PartyPicture(party: c, size: 70),
                  perk: 'Plays every time you win a level or beat your best!',
                  use: () => progress.selectParty(c),
                  buy: () => progress.buyParty(c),
                ),
              ),
          ],
        ),
      );

  Widget _frameCard(BuildContext context) => _card(
        (tile) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _tile(
              width: tile,
              picture: PlayerAvatar(avatar: 'ball', size: tile * 0.55),
              name: 'None',
              owned: true,
              inUse: progress.frame == null,
              onTap: () {
                progress.selectFrame(null);
                onTap();
              },
            ),
            for (final f in NameFrame.values)
              _tile(
                width: tile,
                picture: PlayerAvatar(avatar: 'ball', frame: f, size: tile * 0.55),
                name: f.label,
                owned: progress.ownsFrame(f),
                inUse: progress.frame == f,
                price: f.price,
                onTap: () => _buyOrUse(
                  context,
                  name: '${f.label} frame',
                  owned: progress.ownsFrame(f),
                  price: f.price,
                  preview: PlayerAvatar(avatar: 'ball', frame: f, size: 80),
                  perk: 'Everyone sees it around your picture on Ranks!',
                  use: () => progress.selectFrame(f),
                  buy: () => progress.buyFrame(f),
                ),
              ),
          ],
        ),
      );

  /// Owned: use it. Otherwise ask before spending, or say how many coins
  /// are missing.
  Future<void> _buyOrUse(
    BuildContext context, {
    required String name,
    required bool owned,
    required int price,
    required Widget preview,
    required String perk,
    required VoidCallback use,
    required bool Function() buy,
  }) async {
    if (owned) {
      use();
      onTap();
      return;
    }
    if (progress.coins < price) {
      onDeny();
      _say(context, 'You need ${price - progress.coins} more coins. Complete levels to earn them!');
      return;
    }
    onTap();
    final yes = await showDialog<bool>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.4),
      builder: (context) => _Confirm(title: name, preview: preview, price: price, action: 'Unlock', perk: perk),
    );
    if (yes == true && buy()) onBought();
  }

  /// Every shape in one card: a small tile per shape showing a single piece.
  Widget _shapeCard(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Palette.edge, width: 1.2),
          boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            // Four tiles a row on most phones, three on narrow ones.
            final perRow = box.maxWidth >= 340 ? 4 : 3;
            final tile = (box.maxWidth - 8 * (perRow - 1)) / perRow;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in Cosmetics.ofKind(CosmeticKind.shape)) _shapeTile(context, c, tile),
                ],
              ),
            );
          },
        ),
      );

  /// One shape: a single piece in its own colour, its name, and what it
  /// takes to get it. No tile background; the shape in use gets a ring.
  Widget _shapeTile(BuildContext context, Cosmetic c, double width) {
    final owned = progress.owns(c);
    final inUse = progress.selected(c.kind) == c;
    final unlock = c.unlock;
    final status = inUse
        ? Icon(Icons.check_circle_rounded, size: 18, color: Palette.success)
        : owned
            ? Text('Use', style: PopType.of(12, 900, color: Palette.accent))
            : switch (unlock) {
                CoinUnlock(:final price) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CoinIcon(size: 14),
                      const SizedBox(width: 3),
                      Text('$price',
                          style: PopType.of(12, 900,
                              color: progress.coins >= price ? Palette.ink : Palette.inkSoft, numbers: true)),
                    ],
                  ),
                GiftUnlock(:final level) => Text('Lv $level gift', style: PopType.of(11, 900, color: Palette.inkSoft)),
                _ => const SizedBox.shrink(),
              };
    return GestureDetector(
      onTap: () => _tapItem(context, c),
      child: Container(
        width: width,
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: inUse ? Palette.success : Colors.transparent, width: 2.5),
        ),
        child: Column(
          children: [
            Opacity(
              opacity: owned ? 1 : 0.75,
              child: GlossyBall(color: c.shape.signature, size: width * 0.5, shape: c.shape),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(c.name, maxLines: 1, style: PopType.of(13, 900)),
            ),
            const SizedBox(height: 3),
            SizedBox(height: 18, child: Center(child: status)),
          ],
        ),
      ),
    );
  }

  /// Light, dark or follow the phone; the same setting as in the pause menu.
  /// Faces on the balls, and light or dark: right where the shapes are
  /// chosen, so the whole look is set in one place.
  Widget _lookCard() => Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => Column(
            children: [
              ToggleRow(
                icon: Icons.emoji_emotions_rounded,
                label: 'Faces',
                value: settings.faces,
                onChanged: (v) {
                  settings.faces = v;
                  onTap();
                },
              ),
              ThemeRow(
                value: settings.theme,
                onChanged: (v) {
                  settings.theme = v;
                  onTap();
                },
              ),
            ],
          ),
        ),
      );

  /// Owned: use it. Coin item: ask before spending. Otherwise say how to get it.
  Future<void> _tapItem(BuildContext context, Cosmetic c) async {
    if (progress.selected(c.kind) == c) return;
    if (progress.owns(c)) {
      progress.select(c);
      onTap();
      return;
    }
    final unlock = c.unlock;
    if (unlock is CoinUnlock && progress.coins >= unlock.price) {
      onTap();
      final yes = await showDialog<bool>(
        context: context,
        barrierColor: Palette.scrim.withValues(alpha: 0.4),
        builder: (context) => _Confirm(
          title: c.name,
          preview: c.kind != CosmeticKind.sky
              ? CosmeticSwatch(cosmetic: c, height: 52)
              : CosmeticSwatch(cosmetic: c, height: 48, wide: true),
          price: unlock.price,
          action: 'Unlock',
          perk: c.kind == CosmeticKind.shape ? shapePerk(c.shape) : null,
        ),
      );
      if (yes == true && progress.buy(c)) {
        progress.select(c);
        onBought();
      }
      return;
    }
    onDeny();
    final message = switch (unlock) {
      CoinUnlock(:final price) => 'You need ${price - progress.coins} more coins. Complete levels to earn them!',
      GiftUnlock(:final level) => 'Complete level $level to win ${c.name}!',
      _ => '',
    };
    if (!context.mounted) return;
    _say(context, message);
  }

  void _say(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: PopType.of(15, 800, color: Colors.white)),
          backgroundColor: Palette.ink,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          duration: const Duration(seconds: 2),
        ),
      );
  }
}

/// "Unlock Ocean for 300 coins?" or "Buy 5 bombs for 160 coins?", so coins
/// are never spent by accident.
/// What a shape adds in play, for the unlock card.
String? shapePerk(PieceShape shape) {
  final glyph = popGlyph(shape);
  if (glyph == null) return null;
  final bits = switch (glyph) {
    BitGlyph.heart => 'little hearts',
    BitGlyph.star => 'little stars',
    BitGlyph.petal => 'flower petals',
    BitGlyph.paw => 'paw prints',
    BitGlyph.sprinkle => 'sprinkles',
    BitGlyph.diamond => 'tiny gems',
    BitGlyph.leaf => 'leaves',
    BitGlyph.cube => 'jelly cubes',
    BitGlyph.snowflake => 'snowflakes',
    BitGlyph.balloon => 'balloons',
  };
  return 'Its own colours, sparkles on the board, and pops into $bits!';
}

class _Confirm extends StatelessWidget {
  const _Confirm({required this.title, required this.preview, required this.price, required this.action, this.perk});
  final String title;

  /// What the shape adds in play ("Sparkles, and pops into paw prints").
  final String? perk;
  final Widget preview;
  final int price;

  /// The verb on the button: "Unlock" or "Buy".
  final String action;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        width: 320,
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Palette.edge, width: 1.2),
          boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(action.toUpperCase(), style: PopType.panelTitle),
            const SizedBox(height: 6),
            FittedBox(fit: BoxFit.scaleDown, child: Text(title, style: PopType.of(30, 1000, color: Palette.accent))),
            const SizedBox(height: 14),
            preview,
            if (perk case final perk?) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: Palette.cream, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome_rounded, size: 18, color: Palette.gold),
                    const SizedBox(width: 6),
                    Flexible(child: Text(perk, style: PopType.of(14, 900), textAlign: TextAlign.center)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CoinIcon(size: 26),
                const SizedBox(width: 6),
                Text('$price coins', style: PopType.of(20, 1000, numbers: true)),
              ],
            ),
            const SizedBox(height: 18),
            BigButton(
              label: action,
              icon: action == 'Buy' ? Icons.shopping_bag_rounded : Icons.lock_open_rounded,
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: 10),
            SoftButton(label: 'Not now', onPressed: () => Navigator.pop(context, false)),
          ],
        ),
      ),
    );
  }
}

/// A small picture of a celebration for the shop: a few of its pieces.
class PartyPicture extends StatelessWidget {
  const PartyPicture({super.key, required this.party, required this.size});
  final Celebration party;
  final double size;

  static const _mix = [Color(0xFFFF5C8A), Color(0xFFFFB020), Color(0xFF3FA9F5)];

  @override
  Widget build(BuildContext context) {
    final (IconData? icon, List<Color> colors) = switch (party) {
      Celebration.confetti => (Icons.celebration_rounded, _mix),
      Celebration.hearts => (Icons.favorite_rounded, const [Color(0xFFFF5C8A), Color(0xFFE8344E), Color(0xFFFF8FB1)]),
      Celebration.stars => (Icons.star_rounded, const [Color(0xFFFFB020), Color(0xFFFFD23F), Color(0xFFFFE27A)]),
      Celebration.balloons => (null, _mix),
      Celebration.snow => (Icons.ac_unit_rounded, const [Color(0xFF7FD0FF), Color(0xFF4FB6F0), Color(0xFFA8DFFF)]),
      Celebration.fireworks => (Icons.auto_awesome_rounded, const [Color(0xFF9B59F6), Color(0xFFFF4757), Color(0xFFFFB020)]),
      Celebration.gems => (Icons.diamond_rounded, const [Color(0xFF4CD6F0), Color(0xFF9B59F6), Color(0xFF2ED573)]),
      Celebration.rainbow => (Icons.looks_rounded, const [Color(0xFFFF4757), Color(0xFF2ED573), Color(0xFF1E90FF)]),
    };
    Widget piece(int i, double k) => icon != null
        ? Icon(icon, size: size * k, color: colors[i])
        : _Balloon(color: colors[i], size: size * k);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(left: 0, top: size * 0.3, child: piece(0, 0.55)),
          Positioned(left: size * 0.42, top: 0, child: piece(1, 0.62)),
          Positioned(left: size * 0.5, top: size * 0.52, child: piece(2, 0.45)),
        ],
      ),
    );
  }
}

class _Balloon extends StatelessWidget {
  const _Balloon({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Column(
          children: [
            Container(
              width: size * 0.7,
              height: size * 0.8,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.all(Radius.elliptical(size * 0.35, size * 0.4)),
                gradient: RadialGradient(
                  center: const Alignment(-0.4, -0.5),
                  colors: [Color.lerp(color, Colors.white, 0.5)!, color],
                ),
              ),
            ),
            Container(width: 1.5, height: size * 0.2, color: Palette.inkSoft),
          ],
        ),
      );
}
