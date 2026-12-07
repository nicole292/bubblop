import 'package:flutter/material.dart';

import '../game/hud_state.dart';
import '../game/palette.dart';
import '../progress/extras.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'characters.dart';
import 'type.dart';
import 'undo_button.dart';

/// The end of a Classic round: your character peeks over the card (sad, or
/// amazed at a new best), the score counts up, and a bar shows how close
/// you got to your best. Play again is the big button.
class GameOverPanel extends StatelessWidget {
  const GameOverPanel({
    super.key,
    required this.hud,
    required this.onPlayAgain,
    required this.onHome,
    this.avatar = 'cat',
    this.frame,
    this.undoCost,
    this.onUndo,
  });

  /// What taking back the last move costs (0 = free), or null when it
  /// can't be undone.
  final int? undoCost;
  final VoidCallback? onUndo;

  final HudState hud;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;

  /// Your character and frame.
  final String avatar;
  final NameFrame? frame;

  @override
  Widget build(BuildContext context) {
    final isBest = hud.newBest;
    final best = hud.best;
    final ratio = best <= 0 ? 0.0 : (hud.score / best).clamp(0.0, 1.0);
    final cheer = isBest
        ? 'You beat your best!'
        : best > 0 && ratio >= 0.9
            ? 'Soooo close!'
            : ratio >= 0.5
                ? 'Nice try!'
                : 'Keep popping!';
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      builder: (context, t, child) => ColoredBox(
        color: Palette.scrim.withValues(alpha: 0.35 * t.clamp(0.0, 1.0)),
        child: Center(
          child: Transform.scale(
            scale: Curves.easeOutBack.transform(t),
            child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
          ),
        ),
      ),
      child: SizedBox(
        width: 310,
        child: BuddyCard(
          avatar: avatar,
          frame: frame,
          expression: isBest ? Expression.wow : Expression.sad,
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 46, 22, 22),
            decoration: BoxDecoration(
              color: Palette.card,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Palette.edge, width: 1.2),
              boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Ribbon(text: isBest ? 'NEW BEST!' : 'ROUND OVER', gold: isBest),
                const SizedBox(height: 6),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: hud.score.toDouble()),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => Text(
                    '${v.round()}',
                    style: PopType.panelScore.copyWith(color: isBest ? Palette.gold : Palette.ink),
                  ),
                ),
                Text(cheer, style: PopType.of(18, 1000, color: isBest ? Palette.gold : Palette.accent)),
                const SizedBox(height: 12),
                if (!isBest && best > 0) ...[
                  _BestBar(ratio: ratio, best: best, toGo: best - hud.score),
                  const SizedBox(height: 16),
                ] else
                  const SizedBox(height: 6),
                if (undoCost case final cost? when onUndo != null) ...[
                  UndoPill(cost: cost, onPressed: onUndo!),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    _RoundButton(icon: Icons.home_rounded, label: 'Home', onTap: onHome),
                    const SizedBox(width: 12),
                    Expanded(child: BigButton(label: 'Play again', icon: Icons.replay_rounded, onPressed: onPlayAgain)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The card's title on a little ribbon: gold for a new best.
class _Ribbon extends StatelessWidget {
  const _Ribbon({required this.text, required this.gold});
  final String text;
  final bool gold;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gold
                ? const [Color(0xFFFFD45C), Color(0xFFF2A900)]
                : [Palette.accent.withValues(alpha: 0.85), Palette.accent],
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (gold) ...[
              const Icon(Icons.emoji_events_rounded, size: 16, color: Colors.white),
              const SizedBox(width: 5),
            ],
            Text(text, style: PopType.of(13, 1000, color: Colors.white, spacing: 1.5)),
          ],
        ),
      );
}

/// How far the score got towards your best, with a crown at the end.
class _BestBar extends StatelessWidget {
  const _BestBar({required this.ratio, required this.best, required this.toGo});
  final double ratio;
  final int best;
  final int toGo;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 14,
                  decoration: BoxDecoration(color: Palette.well, borderRadius: BorderRadius.circular(7)),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: ratio),
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: v.clamp(0.04, 1.0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Palette.buttonStart, Palette.buttonEnd]),
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.emoji_events_rounded, color: Palette.gold, size: 24),
            ],
          ),
          const SizedBox(height: 4),
          Text('$toGo more to beat your best ($best)',
              style: PopType.of(13, 800, color: Palette.inkSoft, numbers: true)),
        ],
      );
}

/// A small round button with a word under it.
class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: Palette.well, shape: BoxShape.circle),
            child: Icon(icon, color: Palette.ink, size: 28),
          ),
        ),
      );
}
