import 'package:flutter/material.dart';

import '../app_info.dart';
import '../game/palette.dart';
import '../online/online.dart';
import '../online/studio_mail.dart';
import '../services/links.dart';
import 'buttons.dart';
import 'glass.dart';
import 'shop_sheet.dart';
import 'type.dart';

/// A letter from the studio, with what's in it.
/// [again]: it was opened before, and its gift already given.
Future<void> showLetter(BuildContext context, Letter letter, {bool again = false}) => showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Palette.scrim.withValues(alpha: 0.45),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          width: 330,
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          decoration: BoxDecoration(
            color: Palette.card,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Palette.edge, width: 1.2),
            boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_iconOf(letter), size: 60, color: letter.hasGift ? Palette.buttonEnd : Palette.accent),
                const SizedBox(height: 4),
                Text(letter.isUpdate ? 'NEW VERSION' : letter.hasGift ? 'A GIFT FOR YOU' : 'A MESSAGE FOR YOU', style: PopType.panelTitle),
                const SizedBox(height: 6),
                Text(letter.title, textAlign: TextAlign.center, style: PopType.of(25, 1000, color: Palette.accent)),
                if (letter.body.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(letter.body, textAlign: TextAlign.center, style: PopType.of(16, 800).copyWith(height: 1.3)),
                ],
                if (letter.hasGift) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      if (letter.coins > 0)
                        FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const CoinIcon(size: 30),
                          const SizedBox(width: 6),
                          Text('+${letter.coins}', style: PopType.of(24, 1000, numbers: true)),
                        ])),
                      if (letter.item case final item? when letter.count > 0)
                        FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
                          PowerUpBadge(item: item, size: 34),
                          const SizedBox(width: 6),
                          Text('${item.label} ×${letter.count}', style: PopType.of(17, 1000)),
                        ])),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Text('from ${AppInfo.studio}', style: PopType.of(13, 800, color: Palette.inkSoft)),
                const SizedBox(height: 16),
                if (again && letter.hasGift) ...[
                  Text('You already have this gift.', style: PopType.of(14, 800, color: Palette.inkSoft)),
                  const SizedBox(height: 10),
                ],
                if (letter.isUpdate && letter.isForMe && AppInfo.store != null) ...[
                  BigButton(
                    label: 'Update',
                    icon: Icons.system_update_rounded,
                    onPressed: () {
                      Navigator.pop(context);
                      Links.open(AppInfo.store!);
                    },
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Later', style: PopType.of(16, 900, color: Palette.inkSoft)),
                  ),
                ] else
                  BigButton(
                    label: letter.hasGift && !again ? 'Collect' : 'OK',
                    icon: Icons.check_rounded,
                    onPressed: () => Navigator.pop(context),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

IconData _iconOf(Letter l) => l.isUpdate
    ? Icons.system_update_rounded
    : l.hasGift
        ? Icons.redeem_rounded
        : Icons.mail_rounded;

/// The mailbox: news and gifts from the studio, to read again.
Future<void> showMailbox(BuildContext context, {required Online online, required VoidCallback onTap}) => showDialog<void>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.45),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380, maxHeight: 560),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: BoxDecoration(color: Palette.card, borderRadius: BorderRadius.circular(30), border: Border.all(color: Palette.edge, width: 1.2)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                const SizedBox(width: 6),
                Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('Mailbox', style: PopType.of(24, 1000)))),
                IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: Palette.inkSoft)),
              ]),
              const SizedBox(height: 6),
              Flexible(
                child: ListenableBuilder(
                  listenable: online,
                  builder: (context, _) => online.mail.isEmpty
                      ? SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 18, 10, 26),
                            child: Text(
                              'Nothing here yet. News and gifts from ${AppInfo.studio} will be kept here.',
                              textAlign: TextAlign.center,
                              style: PopType.of(16, 800, color: Palette.inkSoft).copyWith(height: 1.3),
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: online.mail.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) => _MailRow(
                            letter: online.mail[i],
                            onPressed: () {
                              onTap();
                              showLetter(context, online.mail[i], again: true);
                            },
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

class _MailRow extends StatelessWidget {
  const _MailRow({required this.letter, required this.onPressed});
  final Letter letter;
  final VoidCallback onPressed;

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  @override
  Widget build(BuildContext context) {
    final sent = letter.sent;
    return Material(
      color: Palette.well,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(_iconOf(letter), size: 30, color: letter.hasGift ? Palette.buttonEnd : Palette.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(letter.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: PopType.of(16, 1000)),
                    if (letter.body.isNotEmpty)
                      Text(letter.body, maxLines: 1, overflow: TextOverflow.ellipsis, style: PopType.of(13, 800, color: Palette.inkSoft)),
                  ],
                ),
              ),
              if (sent != null) ...[
                const SizedBox(width: 8),
                Text('${sent.day} ${_months[sent.month - 1]}', style: PopType.of(12, 900, color: Palette.inkSoft)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
