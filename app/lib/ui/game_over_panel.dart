import 'package:flutter/material.dart';

import '../game/hud_state.dart';
import '../game/palette.dart';
import '../progress/extras.dart';
import 'avatar.dart';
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
    final theme = ResultTheme.of(avatar);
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
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 50, 20, 18),
                decoration: resultCardDecoration(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TitleRibbon(
                      text: isBest ? 'NEW BEST!' : 'ROUND OVER',
                      colors: theme.ribbon,
                    ),
                    const SizedBox(height: 2),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: hud.score.toDouble()),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) {
                        final score = Text(
                          '${v.round()}',
                          style: PopType.panelScore.copyWith(
                            color: Palette.ink,
                          ),
                        );
                        return isBest
                            ? SunRays(size: 200, child: score)
                            : score;
                      },
                    ),
                    Text(
                      cheer,
                      style: PopType.of(22, 1000, color: Palette.ink),
                    ),
                    if (undoCost case final cost? when onUndo != null) ...[
                      const SizedBox(height: 12),
                      GameButton(
                        label: 'Undo move',
                        icon: Icons.undo_rounded,
                        theme: theme,
                        filled: false,
                        height: 46,
                        onPressed: onUndo!,
                        corner: UndoPrice(cost: cost, size: 0.8),
                      ),
                      const SizedBox(height: 4),
                    ],
                    const SizedBox(height: 12),
                    if (!isBest && best > 0) ...[
                      _BestBar(ratio: ratio, best: best, theme: theme),
                      const SizedBox(height: 18),
                    ] else
                      const SizedBox(height: 6),
                    GameButton(
                      label: 'Play again',
                      icon: Icons.replay_rounded,
                      theme: theme,
                      onPressed: onPlayAgain,
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 8,
                top: 8,
                child: CornerAction(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  onTap: onHome,
                  theme: theme,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How far the score got towards your best: a round, chunky track that
/// fills in the player's colour, ending at a gold crown badge, with a line
/// under it saying what it is.
class _BestBar extends StatelessWidget {
  const _BestBar({
    required this.ratio,
    required this.best,
    required this.theme,
  });
  final double ratio;
  final int best;
  final ResultTheme theme;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 34,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Positioned(
              left: 0,
              right: 14,
              child: Container(
                height: 20,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Palette.well,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Palette.pipEmpty, width: 1.5),
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: ratio),
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: v.clamp(0.06, 1.0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [theme.light, theme.mid],
                        ),
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // The crown, on a round gold badge at the end.
            Positioned(
              right: 0,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFE07A), Color(0xFFF2A900)],
                  ),
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x40B06F00),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Your best score: $best',
        style: PopType.of(13, 900, color: Palette.inkSoft, numbers: true),
      ),
    ],
  );
}
