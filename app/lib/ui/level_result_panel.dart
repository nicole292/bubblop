import 'package:flutter/material.dart';
import 'package:pop_core/pop_core.dart';

import '../game/hud_state.dart';
import '../game/palette.dart';
import '../progress/achievements.dart';
import '../progress/extras.dart';
import '../progress/progress.dart';
import '../progress/rewards.dart';
import 'avatar.dart';
import 'characters.dart';
import 'gift_box.dart';
import 'glass.dart';
import 'goal_icon.dart';
import 'lucky_spin.dart' show StarRow;
import 'result_parts.dart';
import 'type.dart';
import 'undo_button.dart';

/// The end of a level round. A win shows the goals ticked, the coins earned,
/// the gift to open (if any) and Next level; a loss shows how close each
/// goal got, with Try again.
class LevelResultPanel extends StatelessWidget {
  const LevelResultPanel({
    super.key,
    required this.hud,
    required this.onNext,
    required this.onReplay,
    required this.onLevels,
    required this.onGiftOpen,
    this.avatar = 'cat',
    this.frame,
    this.undoCost,
    this.onUndo,
  });

  /// Your character, peeking over the card, and its frame.
  final String avatar;
  final NameFrame? frame;

  /// What taking back the losing move costs (0 = free), or null when it
  /// can't be undone.
  final int? undoCost;
  final VoidCallback? onUndo;

  final HudState hud;
  final VoidCallback onNext;
  final VoidCallback onReplay;
  final VoidCallback onLevels;
  final VoidCallback onGiftOpen;

  @override
  Widget build(BuildContext context) {
    final clear = hud.levelClear;
    final theme = ResultTheme.of(avatar);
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
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 330),
        child: BuddyCard(
          avatar: avatar,
          frame: frame,
          size: 84,
          expression: clear == null
              ? Expression.sad
              : (clear.stars == 3 ? Expression.wow : Expression.happy),
          child: Stack(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.fromLTRB(20, 50, 20, 18),
                decoration: resultCardDecoration(),
                child: SingleChildScrollView(
                  child: clear != null ? _won(clear, theme) : _lost(theme),
                ),
              ),
              // Small corner buttons: the level map, and Replay after a win.
              Positioned(
                left: 24,
                top: 8,
                child: CornerAction(
                  icon: Icons.map_rounded,
                  label: 'Levels',
                  onTap: onLevels,
                  theme: theme,
                ),
              ),
              if (clear != null)
                Positioned(
                  right: 24,
                  top: 8,
                  child: CornerAction(
                    icon: Icons.replay_rounded,
                    label: 'Replay',
                    onTap: onReplay,
                    theme: theme,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// A win: the level on a ribbon, the stars over turning rays, a cheer,
  /// what you earned, and Next level.
  Widget _won(LevelClear clear, ResultTheme theme) {
    final last = clear.level >= Campaign.count;
    final cheer = switch (clear.stars) {
      3 => 'Amazing!',
      2 => 'Great!',
      _ => 'Nice!',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TitleRibbon(text: 'LEVEL ${clear.level}', colors: theme.ribbon),
        const SizedBox(height: 2),
        SunRays(
          size: 200,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: StarRow(stars: clear.stars, size: 54),
          ),
        ),
        const SizedBox(height: 2),
        OutlinedTitle(text: cheer, colors: [theme.mid, theme.deep], outline: false),
        const SizedBox(height: 12),
        if (clear.firstTime) ...[
          _Rewards(
            children: [
              _CoinBadge(coins: clear.coins),
              if (clear.gift != GiftKind.none &&
                  clear.giftContents != null) ...[
                const SizedBox(height: 10),
                GiftBox(
                  kind: clear.gift,
                  contents: clear.giftContents!,
                  duplicateCosmetic: clear.duplicateCosmetic,
                  onOpen: onGiftOpen,
                ),
              ],
            ],
          ),
        ] else if (clear.newBest)
          Text(
            'New best: ${clear.score} points!',
            style: PopType.of(15, 900, color: Palette.gold, numbers: true),
          ),
        const SizedBox(height: 18),
        if (!last)
          GameButton(
            label: 'Next level',
            icon: Icons.arrow_forward_rounded,
            theme: theme,
            onPressed: onNext,
          ),
      ],
    );
  }

  /// A loss: the level on the ribbon, what happened, how close each
  /// goal got, then Try again.
  Widget _lost(ResultTheme theme) {
    final close = hud.goals.every((g) => g.progress >= g.goal.target * 0.75);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TitleRibbon(
          text: 'LEVEL ${hud.levelNumber}',
          colors: theme.ribbon,
        ),
        const SizedBox(height: 10),
        OutlinedTitle(
          text: close
              ? 'So close!'
              : hud.dropsLeft == 0
              ? 'Out of drops!'
              : 'Out of room!',
          colors: [theme.mid, theme.deep],
          outline: false,
          size: 34,
        ),
        const SizedBox(height: 14),
        for (final g in hud.goals) ...[
          _GoalResult(view: g, showBar: true, theme: theme),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 10),
        GameButton(
          label: 'Try again',
          icon: Icons.replay_rounded,
          theme: theme,
          onPressed: onReplay,
        ),
        if (undoCost case final cost? when onUndo != null) ...[
          const SizedBox(height: 16),
          GameButton(
            label: 'Undo move',
            icon: Icons.undo_rounded,
            theme: theme,
            filled: false,
            height: 46,
            onPressed: onUndo!,
            corner: UndoPrice(cost: cost, size: 0.8),
          ),
        ],
      ],
    );
  }
}

/// The end-of-round card: one plain box with a soft shadow.
BoxDecoration resultCardDecoration() => BoxDecoration(
  color: Palette.card,
  borderRadius: BorderRadius.circular(32),
  boxShadow: const [
    BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12)),
  ],
);

/// What a win paid, under a small heading.
class _Rewards extends StatelessWidget {
  const _Rewards({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'REWARDS',
            style: PopType.of(11, 1000, color: Palette.inkSoft, spacing: 1.6),
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}

class _GoalResult extends StatelessWidget {
  const _GoalResult({required this.view, required this.theme, this.showBar = false});
  final ResultTheme theme;
  final GoalView view;
  final bool showBar;

  @override
  Widget build(BuildContext context) {
    final goal = view.goal;
    final fraction = (view.progress / goal.target).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
      child: Column(
        children: [
          Row(
            children: [
              view.met
                  ? Icon(
                      Icons.check_circle_rounded,
                      size: 24,
                      color: Palette.success,
                    )
                  : GoalIcon(kind: goal.kind, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(goal.text, style: PopType.of(15, 900)),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                goalCount(goal, view.progress),
                style: PopType.of(
                  15,
                  900,
                  color: view.met ? Palette.success : Palette.inkSoft,
                  numbers: true,
                ),
              ),
            ],
          ),
          if (showBar) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 8,
                backgroundColor: Palette.pipEmpty,
                color: view.met ? Palette.success : theme.mid,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Small gold chips for achievements unlocked this round.
class AchievementChips extends StatelessWidget {
  const AchievementChips({super.key, required this.achievements});
  final List<Achievement> achievements;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        for (final a in achievements)
          Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
            decoration: BoxDecoration(
              color: Palette.cream,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Palette.gold, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events_rounded, size: 18, color: Palette.gold),
                const SizedBox(width: 5),
                Text(a.title, style: PopType.of(13, 900)),
                const SizedBox(width: 6),
                const CoinIcon(size: 16),
                const SizedBox(width: 3),
                Text('+${a.coins}', style: PopType.of(13, 900, numbers: true)),
              ],
            ),
          ),
      ],
    );
  }
}

/// The coins a level paid, as a gold badge at the top of the card.
class _CoinBadge extends StatelessWidget {
  const _CoinBadge({required this.coins});
  final int coins;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.elasticOut,
      builder: (context, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 5, 16, 5),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFF3C4), Color(0xFFFFE08A)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFF0A000), width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40F0A000),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CoinIcon(size: 28),
            const SizedBox(width: 6),
            Text(
              '+$coins coins',
              style: PopType.of(
                19,
                1000,
                color: const Color(0xFF7A4A00),
                numbers: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
