import 'package:flutter/material.dart';

import '../app_info.dart';
import '../game/palette.dart';
import '../online/studio_mail.dart';
import 'buttons.dart';
import 'glass.dart';
import 'shop_sheet.dart';
import 'type.dart';

/// A letter from the studio, with what's in it.
Future<void> showLetter(BuildContext context, Letter letter) => showDialog<void>(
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
                Icon(letter.hasGift ? Icons.redeem_rounded : Icons.mail_rounded, size: 60, color: letter.hasGift ? Palette.buttonEnd : Palette.accent),
                const SizedBox(height: 4),
                Text(letter.hasGift ? 'A GIFT FOR YOU' : 'A MESSAGE FOR YOU', style: PopType.panelTitle),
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
                BigButton(
                  label: letter.hasGift ? 'Collect' : 'OK',
                  icon: Icons.check_rounded,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
