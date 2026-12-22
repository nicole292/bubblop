import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../progress/cosmetics.dart';
import '../progress/progress.dart';
import '../online/online.dart';
import '../render/effects.dart' show BitGlyph;
import '../render/piece_shapes.dart' show popGlyph;
import '../services/settings.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'glass.dart';
import 'leaderboard_screen.dart' show showProfile;
import 'light_line.dart';
import 'swatches.dart';
import 'type.dart';

/// You, the look of the game, and every shape. Owned shapes can be used with a tap;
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
                      if (online != null) ...[
                        _characterCard(context, online!),
                        const SizedBox(height: 14),
                      ],
                      _lookCard(),
                      const SizedBox(height: 14),
                      _section('Shapes'),
                      _shapeCard(context),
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

  /// Your character, big, with a button to change it and your name.
  Widget _characterCard(BuildContext context, Online online) => ListenableBuilder(
        listenable: online,
        builder: (context, _) => GestureDetector(
          onTap: () {
            onTap();
            showProfile(context, online: online, progress: progress, onTap: onTap);
          },
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF9B7BFF), Color(0xFF7B5CFF)]),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
              boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Row(
              children: [
                PlayerAvatar(avatar: online.avatar, size: 92),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(online.name ?? 'My Blop', maxLines: 1, overflow: TextOverflow.ellipsis, style: PopType.of(22, 1000, color: Colors.white)),
                      const SizedBox(height: 2),
                      Text('Change your name and your Blop', style: PopType.of(13, 800, color: const Color(0xE6FFFFFF))),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Palette.buttonStart, Palette.buttonEnd]),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [BoxShadow(color: Palette.buttonBase, offset: Offset(0, 3))],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.edit_rounded, color: Colors.white, size: 18),
                            const SizedBox(width: 5),
                            Text('Edit', style: PopType.of(15, 1000, color: Colors.white)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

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
            final shapes = Cosmetics.ofKind(CosmeticKind.shape);
            // One size for every name and price, small enough for the longest.
            final text = PopType.fitAll(context, [
              for (final c in shapes) ...[
                c.name,
                if (c.unlock case GiftUnlock(:final level)) 'Lv $level gift',
              ],
            ], tile - _tileInset * 2, max: 15);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in shapes) _shapeTile(context, c, tile, text),
                ],
              ),
            );
          },
        ),
      );

  /// The ring around the shape in use, and the room it and the padding take
  /// on each side of a tile.
  static const _tileRing = 2.5;
  static const _tileInset = 4.5;

  /// One shape: a single piece in its own colour, its name, and what it
  /// takes to get it. No tile background; the shape in use gets a ring.
  Widget _shapeTile(BuildContext context, Cosmetic c, double width, double text) {
    final owned = progress.owns(c);
    final inUse = progress.selected(c.kind) == c;
    final unlock = c.unlock;
    final status = inUse
        ? Icon(Icons.check_circle_rounded, size: 18, color: Palette.success)
        : owned
            ? Text('Use', style: PopType.of(text, 900, color: Palette.accent))
            : switch (unlock) {
                CoinUnlock(:final price) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CoinIcon(size: 14),
                      const SizedBox(width: 3),
                      Text('$price',
                          style: PopType.of(text, 900,
                              color: progress.coins >= price ? Palette.ink : Palette.inkSoft, numbers: true)),
                    ],
                  ),
                GiftUnlock(:final level) => Text('Lv $level gift', style: PopType.of(text, 900, color: Palette.inkSoft)),
                _ => const SizedBox.shrink(),
              };
    return GestureDetector(
      onTap: () => _tapItem(context, c),
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: _tileInset - _tileRing, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: inUse ? Palette.success : Colors.transparent, width: _tileRing),
        ),
        child: Column(
          children: [
            Opacity(
              opacity: owned ? 1 : 0.75,
              child: GlossyBall(color: Palette.tone(c.shape.signature), size: width * 0.5, shape: c.shape),
            ),
            const SizedBox(height: 6),
            Text(c.name, maxLines: 1, softWrap: false, style: PopType.of(text, 900)),
            const SizedBox(height: 3),
            SizedBox(height: math.max(18, MediaQuery.textScalerOf(context).scale(text) * 1.25), child: Center(child: status)),
          ],
        ),
      ),
    );
  }

  /// Faces on the balls, light or dark, and how shiny or light the colours are: right
  /// where the shapes are chosen, so the whole look is set in one place.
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
              LightLine(settings: settings),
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
