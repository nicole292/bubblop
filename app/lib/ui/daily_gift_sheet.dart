import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../progress/daily.dart';
import '../progress/progress.dart';
import 'buttons.dart';
import 'glass.dart';
import 'shop_sheet.dart';
import 'type.dart';

/// The daily gift: the week of gifts in a row with today's picked out, and
/// an Open button. Opening pays it ([Progress.claimGift]).
Future<void> showDailyGift(BuildContext context, {required Progress progress, VoidCallback? onOpen}) {
  final gift = progress.pendingGift(DateTime.now());
  if (gift == null) return Future.value();
  return showDialog<void>(
    context: context,
    barrierColor: Palette.scrim.withValues(alpha: 0.45),
    builder: (context) => _DailyGiftSheet(progress: progress, gift: gift, onOpen: onOpen),
  );
}

class _DailyGiftSheet extends StatefulWidget {
  const _DailyGiftSheet({required this.progress, required this.gift, this.onOpen});
  final Progress progress;
  final DailyGift gift;
  final VoidCallback? onOpen;

  @override
  State<_DailyGiftSheet> createState() => _DailyGiftSheetState();
}

class _DailyGiftSheetState extends State<_DailyGiftSheet> {
  bool _opened = false;

  void _open() {
    if (widget.progress.claimGift(DateTime.now()) == null) {
      Navigator.pop(context);
      return;
    }
    widget.onOpen?.call();
    setState(() => _opened = true);
  }

  @override
  Widget build(BuildContext context) {
    final today = widget.gift.day;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        width: 340,
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [BoxShadow(color: Color(0x40203A6B), blurRadius: 30, offset: Offset(0, 12))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('DAILY GIFT', style: PopType.panelTitle),
            const SizedBox(height: 4),
            Text('Day $today', style: PopType.of(30, 1000, color: Palette.accent)),
            Text(
              today == 1 ? 'Come back tomorrow for a bigger gift!' : 'Day $today in a row, keep it going!',
              textAlign: TextAlign.center,
              style: PopType.of(13, 800, color: Palette.inkSoft),
            ),
            const SizedBox(height: 14),
            // The week: past days ticked, today big, the rest waiting.
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [for (final g in DailyGift.week) _Day(gift: g, today: today, opened: _opened)],
            ),
            const SizedBox(height: 18),
            if (_opened) ...[
              Text('You got', style: PopType.of(14, 900, color: Palette.inkSoft)),
              const SizedBox(height: 4),
              _Prize(gift: widget.gift),
              const SizedBox(height: 16),
              BigButton(label: 'Great!', icon: Icons.check_rounded, onPressed: () => Navigator.pop(context)),
            ] else
              BigButton(label: 'Open', icon: Icons.card_giftcard_rounded, onPressed: _open),
          ],
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.gift, required this.today, required this.opened});
  final DailyGift gift;
  final int today;
  final bool opened;

  @override
  Widget build(BuildContext context) {
    final isToday = gift.day == today;
    final done = gift.day < today || (isToday && opened);
    final big = gift.day == 7;
    return Container(
      width: big ? 92 : 64,
      height: 74,
      decoration: BoxDecoration(
        color: isToday ? Palette.accent.withValues(alpha: 0.12) : Palette.well,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isToday ? Palette.accent : Colors.transparent, width: 2.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Day ${gift.day}', style: PopType.of(11, 900, color: Palette.inkSoft)),
          const SizedBox(height: 4),
          if (done)
            Icon(Icons.check_circle_rounded, color: Palette.success, size: 26)
          else if (gift.powerUp case final p?)
            PowerUpBadge(item: p, size: 26)
          else
            Icon(big ? Icons.redeem_rounded : Icons.card_giftcard_rounded,
                color: big ? Palette.accent : Palette.gold, size: 26),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CoinIcon(size: 13),
              const SizedBox(width: 2),
              Text('${gift.coins}', style: PopType.of(12, 1000, numbers: true)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Prize extends StatelessWidget {
  const _Prize({required this.gift});
  final DailyGift gift;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.5, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      builder: (context, s, child) => Transform.scale(scale: s, child: child),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CoinIcon(size: 30),
          const SizedBox(width: 6),
          Text('+${gift.coins}', style: PopType.of(26, 1000, numbers: true)),
          if (gift.powerUp case final p?) ...[
            const SizedBox(width: 14),
            PowerUpBadge(item: p, size: 34),
            const SizedBox(width: 6),
            Text(p.label, style: PopType.of(18, 1000)),
          ],
        ],
      ),
    );
  }
}
