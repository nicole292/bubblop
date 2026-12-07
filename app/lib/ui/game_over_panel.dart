import 'package:flutter/material.dart';

import '../game/hud_state.dart';
import '../game/palette.dart';
import '../progress/extras.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'characters.dart';
import 'level_result_panel.dart' show resultCardDecoration;
import 'result_parts.dart';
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
            padding: const EdgeInsets.fromLTRB(20, 50, 20, 18),
            decoration: resultCardDecoration(won: isBest),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TitleRibbon(text: isBest ? 'NEW BEST!' : 'ROUND OVER', colors: isBest ? RibbonColors.gold : RibbonColors.red),
                const SizedBox(height: 2),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: hud.score.toDouble()),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) {
                    final score = Text(
                      '${v.round()}',
                      style: PopType.panelScore.copyWith(color: isBest ? Palette.gold : Palette.ink),
                    );
                    return isBest ? SunRays(size: 200, child: score) : score;
                  },
                ),
                OutlinedTitle(
                  text: cheer,
                  size: 24,
                  colors: isBest ? const [Color(0xFFFFD45C), Color(0xFFF29100)] : const [Color(0xFFFF6B6B), Color(0xFFD62F45)],
                ),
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
                    RoundAction(icon: Icons.home_rounded, label: 'Home', onTap: onHome),
                    const SizedBox(width: 12),
                    Expanded(child: BigButton(label: 'Play again', icon: Icons.replay_rounded, onPressed: onPlayAgain, snow: false)),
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
