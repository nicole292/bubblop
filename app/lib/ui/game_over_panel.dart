import 'package:flutter/material.dart';

import '../game/hud_state.dart';
import '../game/palette.dart';
import '../progress/extras.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'characters.dart';
import 'end_card.dart';
import 'type.dart';

/// The end of a Classic round: your character peeks out of the bubbly sky
/// at the top of the card (sad, or amazed at a new best), a cheer, your
/// score and your best side by side, then Play again with Home and Undo
/// as round bubbles under it.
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
        ? 'New best!'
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
          child: EndCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const EndKicker('ROUND OVER'),
                const SizedBox(height: 2),
                EndTitle(cheer, size: 34),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: EndStat(
                        label: 'SCORE',
                        highlight: isBest,
                        value: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: hud.score.toDouble()),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, _) => Text('${v.round()}', style: PopType.of(30, 1000, numbers: true)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: EndStat(
                        label: 'BEST',
                        icon: Icon(Icons.emoji_events_rounded, color: Palette.gold, size: 24),
                        value: Text('$best', style: PopType.of(30, 1000, numbers: true)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                BigButton(label: 'Play again', icon: Icons.replay_rounded, onPressed: onPlayAgain, festive: false),
                const SizedBox(height: 14),
                BubbleActions(
                  children: [
                    BubbleAction(icon: Icons.home_rounded, label: 'Home', onTap: onHome),
                    if (undoCost case final cost? when onUndo != null) UndoBubble(cost: cost, onTap: onUndo!),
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
