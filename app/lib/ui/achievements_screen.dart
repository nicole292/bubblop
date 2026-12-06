import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../progress/achievements.dart';
import '../progress/medals.dart';
import '../progress/progress.dart';
import 'glass.dart';
import 'medal_badge.dart';
import 'type.dart';

/// Medals (bronze to diamond, compared on Ranks) and the one-off awards,
/// with progress and coin rewards. Coins are paid the moment one unlocks.
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key, required this.progress, required this.onBack});

  final Progress progress;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final earned = Achievements.all.where((a) => progress.hasAchievement(a.id)).length;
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
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Medals', style: PopType.of(26, 1000, color: Colors.white)),
                        ),
                        Text('${progress.medalPoints} medal points',
                            style: PopType.of(13, 800, color: const Color(0xD9FFFFFF), numbers: true)),
                      ],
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
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                    children: [
                      _MedalGrid(progress: progress),
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                        child: Text('Awards  $earned/${Achievements.all.length}',
                            style: PopType.of(20, 1000, color: Colors.white)),
                      ),
                      for (final a in Achievements.all) ...[
                        _AchievementCard(achievement: a, progress: progress),
                        const SizedBox(height: 12),
                      ],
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
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.achievement, required this.progress});
  final Achievement achievement;
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final done = progress.hasAchievement(achievement.id);
    final (have, need) = progress.achievementProgress(achievement);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Palette.edge, width: 1.2),
        boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: done
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFD45C), Palette.gold],
                    )
                  : null,
              color: done ? null : Palette.well,
            ),
            child: Icon(
              done ? Icons.emoji_events_rounded : Icons.lock_outline_rounded,
              size: 28,
              color: done ? Colors.white : Palette.inkSoft,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(achievement.title, style: PopType.of(17, 1000)),
                const SizedBox(height: 2),
                Text(achievement.description, style: PopType.of(13, 700, color: Palette.inkSoft)),
                if (need > 1 && !done) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: have / need,
                            minHeight: 7,
                            backgroundColor: Palette.pipEmpty,
                            color: Palette.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('$have/$need', style: PopType.of(12, 900, color: Palette.inkSoft, numbers: true)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          done
              ? Icon(Icons.check_circle_rounded, size: 28, color: Palette.success)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CoinIcon(size: 20),
                    const SizedBox(width: 4),
                    Text('${achievement.coins}', style: PopType.of(15, 900, numbers: true)),
                  ],
                ),
        ],
      ),
    );
  }
}

/// Every medal in a white card, three a row: the medal, its name, its tier
/// and a bar to the next tier. Tap one for all its tiers.
class _MedalGrid extends StatelessWidget {
  const _MedalGrid({required this.progress});
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
      decoration: BoxDecoration(
        color: Palette.card,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = (box.maxWidth - 16) / 3;
          return Wrap(
            spacing: 8,
            runSpacing: 14,
            children: [
              for (final k in MedalKind.values) _MedalTile(kind: k, progress: progress, width: w),
            ],
          );
        },
      ),
    );
  }
}

class _MedalTile extends StatelessWidget {
  const _MedalTile({required this.kind, required this.progress, required this.width});
  final MedalKind kind;
  final Progress progress;
  final double width;

  @override
  Widget build(BuildContext context) {
    final tier = progress.medal(kind);
    final have = progress.stat(kind.metric);
    final next = kind.nextTarget(tier);
    final from = tier == MedalTier.none ? 0 : kind.targets[tier.index - 1];
    final fraction = next == null ? 1.0 : ((have - from) / (next - from)).clamp(0.0, 1.0);
    return GestureDetector(
      onTap: () => _details(context),
      child: SizedBox(
        width: width,
        child: Column(
          children: [
            MedalBadge(kind: kind, tier: tier, size: width * 0.56),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: Text(kind.title, style: PopType.of(14, 1000))),
            Text(tier == MedalTier.none ? 'Locked' : tier.label,
                style: PopType.of(12, 900, color: tier == MedalTier.none ? Palette.inkSoft : Color.lerp(tier.color, Colors.black, 0.35)!)),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 6,
                  backgroundColor: Palette.pipEmpty,
                  color: next == null ? const Color(0xFF6FE3FF) : Palette.accent,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(next == null ? 'Max!' : '${_short(have)}/${_short(next)}',
                style: PopType.of(11, 900, color: Palette.inkSoft, numbers: true)),
          ],
        ),
      ),
    );
  }

  static String _short(int n) => n >= 10000 ? '${(n / 1000).floor()}k' : '$n';

  void _details(BuildContext context) {
    final tier = progress.medal(kind);
    showDialog<void>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.4),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          width: 320,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          decoration: BoxDecoration(
            color: Palette.card,
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MedalBadge(kind: kind, tier: tier, size: 96),
              const SizedBox(height: 8),
              Text(kind.title, style: PopType.of(24, 1000)),
              Text(kind.description, textAlign: TextAlign.center, style: PopType.of(14, 800, color: Palette.inkSoft)),
              const SizedBox(height: 14),
              for (final (i, t) in MedalTier.values.skip(1).indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      MedalBadge(kind: kind, tier: tier.index > i ? t : MedalTier.none, size: 34, ribbon: false),
                      const SizedBox(width: 10),
                      Expanded(child: Text(t.label, style: PopType.of(16, 1000))),
                      Text('${kind.targets[i]}', style: PopType.of(15, 900, color: Palette.inkSoft, numbers: true)),
                      const SizedBox(width: 10),
                      tier.index > i
                          ? Icon(Icons.check_circle_rounded, color: Palette.success, size: 22)
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CoinIcon(size: 16),
                                Text(' ${t.coins}', style: PopType.of(13, 900, numbers: true)),
                              ],
                            ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
