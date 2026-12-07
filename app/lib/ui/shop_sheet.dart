import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../progress/power_ups.dart';
import '../progress/progress.dart';
import '../services/ads.dart';
import 'bomb_icon.dart';
import 'glass.dart';
import 'level_result_panel.dart' show WatchAdButton;
import 'type.dart';

/// The shop: a striped awning over the coins you have, special offers (packs
/// of power-ups for less) you can swipe through, then every power-up as a
/// tile with a − / + picker and a Buy button. Opens from the power-up bar
/// while playing, and from a level's card. [highlight] makes that item
/// bounce.
Future<void> showShop(
  BuildContext context, {
  required Progress progress,
  PowerUp? highlight,
  VoidCallback? onBought,
  VoidCallback? onDeny,
}) =>
    showDialog<void>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.45),
      builder: (context) => _ShopSheet(
        progress: progress,
        highlight: highlight,
        onBought: onBought,
        onDeny: onDeny,
      ),
    );

class _ShopSheet extends StatelessWidget {
  const _ShopSheet({required this.progress, this.highlight, this.onBought, this.onDeny});
  final Progress progress;
  final PowerUp? highlight;
  final VoidCallback? onBought;
  final VoidCallback? onDeny;

  @override
  Widget build(BuildContext context) {
    Widget section(String title, IconData icon) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Row(
            children: [
              Icon(icon, size: 18, color: Palette.accent),
              const SizedBox(width: 6),
              Text(title, style: PopType.of(13, 1000, color: Palette.accent, spacing: 1.4)),
            ],
          ),
        );
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 680),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: Container(
            color: Palette.well,
            child: ListenableBuilder(
              listenable: progress,
              builder: (context, _) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Header(coins: progress.coins),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
                      children: [
                        if (Ads.supported) ...[
                          _FreeCoinsCard(progress: progress, onEarned: onBought),
                          const SizedBox(height: 14),
                        ],
                        section('SPECIAL OFFERS', Icons.local_offer_rounded),
                        SizedBox(
                          height: 252,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            clipBehavior: Clip.none,
                            itemCount: Bundle.all.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 10),
                            itemBuilder: (context, i) => _BundleCard(
                              bundle: Bundle.all[i],
                              look: _PackLook.values[i % _PackLook.values.length],
                              progress: progress,
                              onBought: onBought,
                              onDeny: onDeny,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        section('POWER-UPS', Icons.bolt_rounded),
                        LayoutBuilder(
                          builder: (context, box) {
                            final w = (box.maxWidth - 10) / 2;
                            return Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final p in PowerUp.values)
                                  SizedBox(
                                    width: w,
                                    child: _ShopItem(
                                      item: p,
                                      progress: progress,
                                      highlighted: p == highlight,
                                      onBought: onBought,
                                      onDeny: onDeny,
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Earn coins by finishing levels, opening gifts and winning medals.',
                          textAlign: TextAlign.center,
                          style: PopType.of(12, 800, color: Palette.inkSoft),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Free coins for a short video, a few times a day.
class _FreeCoinsCard extends StatelessWidget {
  const _FreeCoinsCard({required this.progress, this.onEarned});
  final Progress progress;
  final VoidCallback? onEarned;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Ads.instance,
      builder: (context, _) {
        final ads = Ads.instance;
        final left = ads.freeCoinsLeft;
        return Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF4CC), Color(0xFFFFE08A)]),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF5B400), width: 2),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 54,
                height: 50,
                child: Stack(
                  children: [
                    const Positioned(left: 0, top: 10, child: CoinIcon(size: 36)),
                    const Positioned(right: 0, bottom: 0, child: CoinIcon(size: 30)),
                    Positioned(
                      right: 2,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(color: const Color(0xFFFF5C8A), borderRadius: BorderRadius.circular(8)),
                        child: Text('FREE', style: PopType.of(10, 1000, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('+${Ads.freeCoins} free coins', style: PopType.of(17, 1000, color: const Color(0xFF7A4A00), numbers: true)),
                    Text(
                      left > 0 ? 'Watch a short video · $left left today' : 'All used up. Come back tomorrow!',
                      style: PopType.of(12, 900, color: const Color(0xB37A4A00)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (left > 0)
                Opacity(
                  opacity: ads.rewardedReady ? 1 : 0.5,
                  child: SizedBox(
                    width: 96,
                    child: WatchAdButton(
                      label: ads.rewardedReady ? 'Watch' : 'Loading',
                      onPressed: () async {
                        if (!ads.rewardedReady) return;
                        if (await ads.watchForFreeCoins()) {
                          progress.earn(Ads.freeCoins);
                          onEarned?.call();
                        }
                      },
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The top, laid out like most game shops: your coins on the left, the
/// title on a ribbon in the middle and a round close button on the right,
/// on a purple band with a soft curved bottom edge.
class _Header extends StatelessWidget {
  const _Header({required this.coins});
  final int coins;

  /// The width kept for the coins and for the close button, so the ribbon
  /// stays in the middle.
  static const _side = 92.0;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _HeaderPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, _HeaderPainter.dip + 12),
        child: Row(
          children: [
            SizedBox(
              width: _side,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(4, 3, 11, 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4A33B8).withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CoinIcon(size: 22),
                        const SizedBox(width: 5),
                        Text('$coins', style: PopType.of(16, 1000, color: Colors.white, numbers: true)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: SizedBox(
                  width: 172,
                  height: 56,
                  child: CustomPaint(
                    painter: _RibbonPainter(),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 1),
                      child: Center(
                        child: Text(
                          'SHOP',
                          style: PopType.of(22, 1000, color: Colors.white, spacing: 2).copyWith(
                            height: 1,
                            shadows: const [Shadow(color: Color(0xFFB8336A), offset: Offset(0, 2.5))],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: _side,
              child: Align(alignment: Alignment.centerRight, child: _CloseButton(onTap: () => Navigator.pop(context))),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round, slightly raised close button.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Close',
      child: Tooltip(
        message: 'Close',
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFF8FA8), Color(0xFFFF5C8A), Color(0xFFE8407A)],
                ),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: const [BoxShadow(color: Color(0x553A2D9E), blurRadius: 0, offset: Offset(0, 3))],
              ),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}

/// The purple band behind the header, with a gloss, a few twinkles and a
/// bottom edge that dips gently in the middle.
class _HeaderPainter extends CustomPainter {
  /// How far the bottom edge dips below its ends.
  static const dip = 12.0;

  static Path _twinkle(Offset at, double s) {
    final p = Path();
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4;
      final d = i.isEven ? s : s * 0.3;
      final q = at + Offset(math.cos(a) * d, math.sin(a) * d);
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final base = size.height - dip;
    Path band(double drop) => Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, base + drop)
      ..quadraticBezierTo(w / 2, size.height + dip * 0.9 + drop, 0, base + drop)
      ..close();

    // A soft shadow on the shop below, then the band itself.
    canvas.drawPath(band(5), Paint()..color = const Color(0x223A2D9E));
    final body = band(0);
    final rect = Offset.zero & size;
    canvas.drawPath(
        body,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFB09AFF), Color(0xFF8E6BFF), Color(0xFF6A4BE0)],
          ).createShader(rect));
    canvas.save();
    canvas.clipPath(body);
    // Gloss over the top half, and a glow behind the ribbon.
    canvas.drawRect(
        Rect.fromLTWH(0, 0, w, size.height * 0.48),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white.withValues(alpha: 0.2), Colors.white.withValues(alpha: 0.04)],
          ).createShader(Rect.fromLTWH(0, 0, w, size.height * 0.48)));
    final glow = Offset(w / 2, size.height * 0.45);
    canvas.drawCircle(
        glow,
        size.height,
        Paint()
          ..shader = RadialGradient(colors: [const Color(0xFFFFC2D6).withValues(alpha: 0.35), const Color(0xFFFFC2D6).withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: glow, radius: size.height)));
    final twinkle = Paint()..color = Colors.white.withValues(alpha: 0.6);
    for (final (x, y, r) in const [(0.3, 0.2, 3.2), (0.72, 0.18, 4.0), (0.26, 0.78, 2.2), (0.77, 0.8, 2.6), (0.5, 0.1, 1.8)]) {
      canvas.drawPath(_twinkle(Offset(w * x, size.height * y), r), twinkle);
    }
    canvas.restore();
    // A thin light rim along the curved edge.
    canvas.drawPath(
        Path()
          ..moveTo(0, base - 1.5)
          ..quadraticBezierTo(w / 2, size.height + dip * 0.9 - 1.5, w, base - 1.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 0.28));
  }

  @override
  bool shouldRepaint(_HeaderPainter old) => false;
}

/// A title ribbon: an orange-pink band, slightly arched, with folded tails
/// tucked behind each end, a gloss and stitching.
class _RibbonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const arch = 3.5;
    final tail = w * 0.16;
    final bandH = h * 0.72;
    final x0 = tail * 0.72;
    final x1 = w - x0;
    final top = arch;
    final bot = top + bandH;

    // The tails: lower than the band, notched at the far end.
    final tailTop = top + h * 0.2;
    final tailBot = tailTop + bandH * 0.86;
    final tailPaint = Paint()
      ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFF7C93), Color(0xFFD9466F)])
          .createShader(Rect.fromLTWH(0, tailTop, w, tailBot - tailTop));
    for (final left in [true, false]) {
      final o = left ? 0.0 : w;
      final d = left ? 1.0 : -1.0;
      final p = Path()
        ..moveTo(o + d * (x0 + tail * 0.5), tailTop)
        ..lineTo(o, tailTop)
        ..lineTo(o + d * tail * 0.34, (tailTop + tailBot) / 2)
        ..lineTo(o, tailBot)
        ..lineTo(o + d * (x0 + tail * 0.5), tailBot)
        ..close();
      canvas.drawPath(p.shift(const Offset(0, 3)), Paint()..color = const Color(0x333A2D9E));
      canvas.drawPath(p, tailPaint);
      // The fold where the tail tucks under the band.
      canvas.drawPath(
          Path()
            ..moveTo(o + d * x0, bot - arch * 0.2)
            ..lineTo(o + d * (x0 + tail * 0.5), tailBot)
            ..lineTo(o + d * x0, tailBot)
            ..close(),
          Paint()..color = const Color(0xFF9E2A55));
    }

    // The band, its top and bottom edges arching up a little.
    final band = Path()
      ..moveTo(x0, top + arch)
      ..quadraticBezierTo(w / 2, top - arch, x1, top + arch)
      ..lineTo(x1, bot + arch)
      ..quadraticBezierTo(w / 2, bot - arch, x0, bot + arch)
      ..close();
    canvas.drawPath(band.shift(const Offset(0, 3)), Paint()..color = const Color(0x443A2D9E));
    canvas.drawPath(
        band,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFB347), Color(0xFFFF7C6E), Color(0xFFFF5C8A)],
          ).createShader(Rect.fromLTRB(x0, top, x1, bot + arch)));
    canvas.save();
    canvas.clipPath(band);
    canvas.drawRect(Rect.fromLTRB(x0, top - arch, x1, top + bandH * 0.42), Paint()..color = Colors.white.withValues(alpha: 0.2));
    canvas.restore();
    // Stitching just inside the top and bottom edges.
    final stitch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.55);
    for (final (y, bend) in [(top + arch + 4, -arch), (bot + arch - 4, -arch)]) {
      const n = 22;
      for (var i = 0; i < n; i += 2) {
        double px(int k) => x0 + 7 + (x1 - x0 - 14) * k / n;
        double py(int k) {
          final t = k / n;
          return y + bend * 2 * (1 - (2 * t - 1) * (2 * t - 1)) / 2;
        }

        canvas.drawLine(Offset(px(i), py(i)), Offset(px(i + 1), py(i + 1)), stitch);
      }
    }
    canvas.drawPath(
        band,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFFE8407A));
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => false;
}

/// One power-up: its badge, how many you have, name, what it does, a − / +
/// picker and a Buy button with the total.
class _ShopItem extends StatefulWidget {
  const _ShopItem({
    required this.item,
    required this.progress,
    required this.highlighted,
    this.onBought,
    this.onDeny,
  });
  final PowerUp item;
  final Progress progress;
  final bool highlighted;
  final VoidCallback? onBought;
  final VoidCallback? onDeny;

  @override
  State<_ShopItem> createState() => _ShopItemState();
}

class _ShopItemState extends State<_ShopItem> with TickerProviderStateMixin {
  int _count = 1;

  /// A pop of the badge and a ring of sparkles after buying.
  late final _bought = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  /// The item asked for bounces in when the shop opens.
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    if (widget.highlighted) _intro.forward();
  }

  @override
  void dispose() {
    _bought.dispose();
    _intro.dispose();
    super.dispose();
  }

  int get _have => widget.progress.stock(widget.item);
  int get _maxMore => PowerUp.maxStock - _have;
  int get _total => widget.item.price * _count;

  void _change(int by) {
    final next = (_count + by).clamp(1, math.max(1, _maxMore)).toInt();
    if (next == _count) return;
    setState(() => _count = next);
  }

  void _buy() {
    if (!widget.progress.buyPowerUp(widget.item, _count)) {
      widget.onDeny?.call();
      return;
    }
    widget.onBought?.call();
    _bought.forward(from: 0);
    setState(() => _count = 1);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final color = item.color;
    final affordable = widget.progress.coins >= _total && _maxMore > 0;
    return AnimatedBuilder(
      animation: _intro,
      builder: (context, child) {
        final t = _intro.value;
        final bounce = widget.highlighted ? 1 + 0.06 * math.sin(t * math.pi * 3) * (1 - t) : 1.0;
        return Transform.scale(scale: bounce, child: child);
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: widget.highlighted ? color : Colors.transparent, width: 2.5),
          boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                // A soft spotlight in the item's colour behind its badge.
                Container(
                  height: 74,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: RadialGradient(colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.06)]),
                  ),
                  alignment: Alignment.center,
                  child: AnimatedBuilder(
                    animation: _bought,
                    builder: (context, _) => PowerUpBadge(item: item, size: 58, burst: _bought.isAnimating ? _bought.value : null),
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(
                      color: _have > 0 ? Palette.accent : Palette.pipEmpty,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('×$_have',
                        style: PopType.of(12, 1000, color: _have > 0 ? Colors.white : Palette.inkSoft, numbers: true)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(fit: BoxFit.scaleDown, child: Text(item.label, style: PopType.of(16, 1000))),
            SizedBox(
              height: 60,
              child: Center(
                child: Text(item.about,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: PopType.of(11, 800, color: Palette.inkSoft).copyWith(height: 1.15)),
              ),
            ),
            const SizedBox(height: 6),
            _Stepper(
              count: _count,
              onLess: _count > 1 ? () => _change(-1) : null,
              onMore: _count < _maxMore ? () => _change(1) : null,
            ),
            const SizedBox(height: 8),
            _BuyButton(total: _total, enabled: affordable, onPressed: affordable ? _buy : widget.onDeny),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.count, this.onLess, this.onMore});
  final int count;
  final VoidCallback? onLess;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, VoidCallback? onTap, String tip) => Tooltip(
          message: tip,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: onTap == null ? Palette.pipEmpty : Palette.accent,
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: Palette.well, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.remove_rounded, onLess, 'Fewer'),
          SizedBox(
            width: 36,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
              child: Text('$count', key: ValueKey(count), textAlign: TextAlign.center, style: PopType.of(18, 1000, numbers: true)),
            ),
          ),
          button(Icons.add_rounded, onMore, 'More'),
        ],
      ),
    );
  }
}

/// The glossy orange-pink Buy button with the price, on a darker edge so
/// it looks pressable. Grey when you can't afford it.
class _BuyButton extends StatelessWidget {
  const _BuyButton({required this.total, required this.enabled, this.onPressed, this.light = false});
  final int total;
  final bool enabled;
  final VoidCallback? onPressed;

  /// White, for a coloured card.
  final bool light;

  @override
  Widget build(BuildContext context) {
    final colors = light
        ? const [Colors.white, Color(0xFFF1EEFF)]
        : enabled
            ? const [Palette.buttonStart, Palette.buttonEnd]
            : const [Color(0xFFC9CEDF), Color(0xFFB4BACF)];
    final base = light ? const Color(0x33000000) : (enabled ? Palette.buttonBase : const Color(0xFF9EA5BC));
    final text = light ? const Color(0xFF2B2340) : Colors.white;
    return Semantics(
      button: true,
      label: 'Buy for $total coins',
      child: GestureDetector(
        onTap: onPressed,
        child: Opacity(
          opacity: light && !enabled ? 0.7 : 1,
          child: Container(
            height: 42,
            decoration: BoxDecoration(
              color: base,
              borderRadius: BorderRadius.circular(21),
            ),
            padding: const EdgeInsets.only(bottom: 4),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
                borderRadius: BorderRadius.circular(21),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CoinIcon(size: 20),
                  const SizedBox(width: 5),
                  Text('$total', style: PopType.of(17, 1000, color: text, numbers: true)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A power-up's picture on a glossy round badge in its colour. [burst]
/// (0–1) pops it and throws a ring of sparkles, after buying.
class PowerUpBadge extends StatelessWidget {
  const PowerUpBadge({super.key, required this.item, this.size = 48, this.burst, this.dim = false});
  final PowerUp item;
  final double size;
  final double? burst;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final b = burst;
    final pop = b == null ? 1.0 : 1 + 0.3 * math.sin(b * math.pi);
    final color = item.color;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (b != null)
            Positioned(
              left: -size * 0.3,
              top: -size * 0.3,
              right: -size * 0.3,
              bottom: -size * 0.3,
              child: IgnorePointer(child: CustomPaint(painter: _SparklePainter(b, color))),
            ),
          Transform.scale(
            scale: pop,
            child: Opacity(
              opacity: dim ? 0.55 : 1,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.35, -0.45),
                    colors: [Color.lerp(color, Colors.white, 0.5)!, color, Color.lerp(color, Colors.black, 0.28)!],
                    stops: const [0, 0.58, 1],
                  ),
                  border: Border.all(color: Colors.white, width: size * 0.05),
                  boxShadow: [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: size * 0.2, offset: Offset(0, size * 0.06))],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Gloss.
                    Positioned(
                      left: size * 0.16,
                      top: size * 0.1,
                      child: Transform.rotate(
                        angle: -0.5,
                        child: Container(
                          width: size * 0.34,
                          height: size * 0.17,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.all(Radius.elliptical(size * 0.34, size * 0.17)),
                          ),
                        ),
                      ),
                    ),
                    item == PowerUp.bomb
                        ? BombIcon(size: size * 0.6)
                        : CustomPaint(size: Size.square(size * 0.62), painter: _GlyphPainter(item)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The power-ups' pictures, drawn in white with a soft shadow.
class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.item);
  final PowerUp item;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = size.center(Offset.zero);
    final r = s / 2;
    final white = Paint()..color = Colors.white;
    final shadow = Paint()..color = Colors.black.withValues(alpha: 0.22);
    void both(Path p) {
      canvas.drawPath(p.shift(Offset(0, s * 0.04)), shadow);
      canvas.drawPath(p, white);
    }

    switch (item) {
      case PowerUp.bomb:
        break;
      case PowerUp.rainbow:
        for (var i = 0; i < 5; i++) {
          final a = -math.pi / 2 + i * math.pi * 2 / 5;
          final p = c + Offset(math.cos(a), math.sin(a)) * r * 0.62;
          canvas.drawCircle(p + Offset(0, s * 0.03), r * 0.3, shadow);
          canvas.drawCircle(p, r * 0.3, white);
          canvas.drawCircle(p, r * 0.22, Paint()..color = Palette.balls[i % Palette.balls.length]);
          canvas.drawCircle(p + Offset(-r * 0.07, -r * 0.07), r * 0.06, Paint()..color = Colors.white.withValues(alpha: 0.7));
        }
        both(_sparkle(c, r * 0.4));
      case PowerUp.freeze:
        final arm = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = s * 0.1;
        for (final (paint, dy) in [(shadow, s * 0.04), (white, 0.0)]) {
          arm.color = paint.color;
          for (var i = 0; i < 6; i++) {
            final a = i * math.pi / 3 - math.pi / 2;
            final d = Offset(math.cos(a), math.sin(a));
            final o = c + Offset(0, dy);
            canvas.drawLine(o, o + d * r * 0.95, arm);
            final m = o + d * r * 0.55;
            for (final side in [-1.0, 1.0]) {
              final b = a + side * 0.8;
              canvas.drawLine(m, m + Offset(math.cos(b), math.sin(b)) * r * 0.3, arm);
            }
          }
        }
        canvas.drawCircle(c, r * 0.16, Paint()..color = item.color);
      case PowerUp.lightning:
        both(Path()
          ..moveTo(c.dx + r * 0.2, c.dy - r)
          ..lineTo(c.dx - r * 0.55, c.dy + r * 0.12)
          ..lineTo(c.dx - r * 0.02, c.dy + r * 0.12)
          ..lineTo(c.dx - r * 0.22, c.dy + r)
          ..lineTo(c.dx + r * 0.6, c.dy - r * 0.2)
          ..lineTo(c.dx + r * 0.08, c.dy - r * 0.2)
          ..close());
      case PowerUp.swap:
        // Two curved arrows chasing each other round.
        final pen = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = s * 0.13;
        for (final (paint, dy) in [(shadow, s * 0.04), (white, 0.0)]) {
          pen.color = paint.color;
          final o = c + Offset(0, dy);
          final box = Rect.fromCircle(center: o, radius: r * 0.66);
          canvas.drawArc(box, math.pi * 1.1, math.pi * 0.75, false, pen);
          canvas.drawArc(box, math.pi * 0.1, math.pi * 0.75, false, pen);
          for (final a in [math.pi * 1.85, math.pi * 0.85]) {
            final tip = o + Offset(math.cos(a), math.sin(a)) * r * 0.66;
            final dir = a + math.pi / 2;
            final head = Path()
              ..moveTo(tip.dx + math.cos(dir) * r * 0.36, tip.dy + math.sin(dir) * r * 0.36)
              ..lineTo(tip.dx + math.cos(dir + 2.3) * r * 0.3, tip.dy + math.sin(dir + 2.3) * r * 0.3)
              ..lineTo(tip.dx + math.cos(dir - 2.3) * r * 0.3, tip.dy + math.sin(dir - 2.3) * r * 0.3)
              ..close();
            canvas.drawPath(head, Paint()..color = paint.color);
          }
        }
      case PowerUp.fever:
        final flame = Path()
          ..moveTo(c.dx, c.dy + r * 0.95)
          ..cubicTo(c.dx - r * 0.95, c.dy + r * 0.85, c.dx - r * 0.85, c.dy - r * 0.1, c.dx - r * 0.25, c.dy - r * 0.55)
          ..cubicTo(c.dx - r * 0.25, c.dy - r * 0.2, c.dx - r * 0.05, c.dy - r * 0.05, c.dx + r * 0.05, c.dy - r * 0.2)
          ..cubicTo(c.dx + r * 0.05, c.dy - r * 0.55, c.dx + r * 0.1, c.dy - r * 0.8, c.dx + r * 0.05, c.dy - r * 1.0)
          ..cubicTo(c.dx + r * 0.75, c.dy - r * 0.55, c.dx + r * 0.95, c.dy + r * 0.5, c.dx, c.dy + r * 0.95)
          ..close();
        both(flame);
        canvas.drawOval(Rect.fromCenter(center: c + Offset(0, r * 0.45), width: r * 0.6, height: r * 0.8),
            Paint()..color = const Color(0xFFFFD23F));
      case PowerUp.drops:
        final drop = Path()
          ..moveTo(c.dx, c.dy - r)
          ..cubicTo(c.dx + r * 0.25, c.dy - r * 0.55, c.dx + r * 0.78, c.dy - r * 0.05, c.dx + r * 0.78, c.dy + r * 0.3)
          ..arcToPoint(Offset(c.dx - r * 0.78, c.dy + r * 0.3), radius: Radius.circular(r * 0.78))
          ..cubicTo(c.dx - r * 0.78, c.dy - r * 0.05, c.dx - r * 0.25, c.dy - r * 0.55, c.dx, c.dy - r)
          ..close();
        both(drop);
        final tp = TextPainter(
          text: TextSpan(text: '+${PowerUp.extraDrops}', style: PopType.of(s * 0.36, 1000, color: item.color, numbers: true)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, c + Offset(-tp.width / 2, r * 0.32 - tp.height / 2));
    }
  }

  static Path _sparkle(Offset at, double s) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4;
      final d = i.isEven ? s : s * 0.34;
      final p = at + Offset(math.cos(a) * d, math.sin(a) * d);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.item != item;
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * (0.5 + 0.5 * Curves.easeOut.transform(t));
    final fade = (1 - t).clamp(0.0, 1.0);
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi * 2 / 10;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      final paint = Paint()..color = (i.isEven ? Palette.gold : color).withValues(alpha: fade);
      final s = 4.0 * fade + 1;
      canvas.drawPath(
        Path()
          ..moveTo(p.dx, p.dy - s * 1.6)
          ..lineTo(p.dx + s * 0.5, p.dy)
          ..lineTo(p.dx, p.dy + s * 1.6)
          ..lineTo(p.dx - s * 0.5, p.dy)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.t != t;
}

/// The packs' colours and pictures: a gift box, a backpack of helpers and
/// a treasure chest.
enum _PackLook {
  gift([Color(0xFFFFB86B), Color(0xFFFF6F61)]),
  bag([Color(0xFF5FD3F3), Color(0xFF3D7BFF)]),
  chest([Color(0xFFB59CFF), Color(0xFF6A4BE0)]);

  const _PackLook(this.colors);
  final List<Color> colors;
}

/// A pack: a tall coloured card with its picture, what's inside, how much
/// you save and a white Buy button. The biggest is the best value.
class _BundleCard extends StatelessWidget {
  const _BundleCard({required this.bundle, required this.look, required this.progress, this.onBought, this.onDeny});
  final Bundle bundle;
  final _PackLook look;
  final Progress progress;
  final VoidCallback? onBought;
  final VoidCallback? onDeny;

  @override
  Widget build(BuildContext context) {
    final affordable = progress.coins >= bundle.price;
    final best = look == _PackLook.chest;
    return SizedBox(
      width: 178,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: look.colors),
              borderRadius: BorderRadius.circular(24),
              border: best ? Border.all(color: const Color(0xFFFFD23F), width: 3) : null,
              boxShadow: [BoxShadow(color: look.colors.last.withValues(alpha: 0.4), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(
              children: [
                Padding(
                  // Room for the "Save" sticker.
                  padding: const EdgeInsets.only(right: 30),
                  child: SizedBox(
                    width: double.infinity,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(bundle.name.toUpperCase(), style: PopType.of(15, 1000, color: Colors.white, spacing: 0.8)),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                SizedBox(height: 70, width: 90, child: CustomPaint(painter: _PackPainter(look))),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(14)),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final e in bundle.items.entries)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PowerUpBadge(item: e.key, size: 24),
                            Text('×${e.value}', style: PopType.of(12, 1000, color: Colors.white, numbers: true)),
                          ],
                        ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  '${bundle.fullPrice}',
                  style: PopType.of(12, 900, color: Colors.white.withValues(alpha: 0.8), numbers: true)
                      .copyWith(decoration: TextDecoration.lineThrough, decorationColor: Colors.white),
                ),
                const SizedBox(height: 2),
                _BuyButton(
                  total: bundle.price,
                  enabled: affordable,
                  light: true,
                  onPressed: affordable
                      ? () {
                          if (progress.buyBundle(bundle)) {
                            onBought?.call();
                          } else {
                            onDeny?.call();
                          }
                        }
                      : onDeny,
                ),
              ],
            ),
          ),
          // How much you save, as a round sticker.
          Positioned(
            right: -6,
            top: -6,
            child: Transform.rotate(
              angle: 0.25,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD23F),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2))],
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('SAVE', style: PopType.of(8, 1000, color: const Color(0xFF7A4A00))),
                    Text('${bundle.saving}', style: PopType.of(13, 1000, color: const Color(0xFF7A4A00), numbers: true)),
                  ],
                ),
              ),
            ),
          ),
          if (best)
            Positioned(
              left: 0,
              right: 0,
              bottom: -9,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFFFFD23F), borderRadius: BorderRadius.circular(10)),
                  child: Text('BEST VALUE', style: PopType.of(10, 1000, color: const Color(0xFF7A4A00), spacing: 0.8)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The pack pictures.
class _PackPainter extends CustomPainter {
  _PackPainter(this.look);
  final _PackLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final c = Offset(w / 2, h / 2);
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, h * 0.95), width: w * 0.8, height: h * 0.12), Paint()..color = const Color(0x33000000));
    switch (look) {
      case _PackLook.gift:
        final box = Rect.fromLTWH(w * 0.18, h * 0.42, w * 0.64, h * 0.52);
        canvas.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(w * 0.06)), Paint()..color = const Color(0xFFFF4D7E));
        final lid = Rect.fromLTWH(w * 0.12, h * 0.3, w * 0.76, h * 0.16);
        canvas.drawRRect(RRect.fromRectAndRadius(lid, Radius.circular(w * 0.05)), Paint()..color = const Color(0xFFFF7A9E));
        final ribbon = Paint()..color = const Color(0xFFFFD23F);
        canvas.drawRect(Rect.fromLTWH(c.dx - w * 0.06, h * 0.3, w * 0.12, h * 0.64), ribbon);
        for (final side in [-1.0, 1.0]) {
          canvas.drawOval(Rect.fromCenter(center: Offset(c.dx + side * w * 0.14, h * 0.2), width: w * 0.26, height: h * 0.2), ribbon);
        }
        canvas.drawCircle(Offset(c.dx, h * 0.27), w * 0.06, Paint()..color = const Color(0xFFFFB020));
      case _PackLook.bag:
        final body = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.2, h * 0.22, w * 0.6, h * 0.72), Radius.circular(w * 0.18));
        canvas.drawArc(Rect.fromLTWH(w * 0.34, h * 0.06, w * 0.32, h * 0.34), math.pi, math.pi, false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = w * 0.06
              ..color = const Color(0xFF1E4FC8));
        canvas.drawRRect(body, Paint()..color = const Color(0xFF2E6BFF));
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.3, h * 0.56, w * 0.4, h * 0.3), Radius.circular(w * 0.08)),
            Paint()..color = const Color(0xFF6FA0FF));
        canvas.drawRect(Rect.fromLTWH(w * 0.3, h * 0.56, w * 0.4, h * 0.06), Paint()..color = const Color(0xFF1E4FC8));
        canvas.drawCircle(Offset(c.dx, h * 0.68), w * 0.04, Paint()..color = const Color(0xFFFFD23F));
        canvas.drawOval(Rect.fromLTWH(w * 0.27, h * 0.28, w * 0.14, h * 0.2), Paint()..color = Colors.white.withValues(alpha: 0.35));
      case _PackLook.chest:
        final body = Rect.fromLTWH(w * 0.12, h * 0.45, w * 0.76, h * 0.48);
        canvas.drawRRect(RRect.fromRectAndRadius(body, Radius.circular(w * 0.05)), Paint()..color = const Color(0xFFB0662E));
        // Treasure glowing out of the open lid.
        canvas.drawOval(Rect.fromLTWH(w * 0.14, h * 0.32, w * 0.72, h * 0.26), Paint()..color = const Color(0xFFFFD23F));
        for (final (dx, dy) in const [(0.3, 0.38), (0.5, 0.33), (0.68, 0.4), (0.42, 0.44), (0.6, 0.46)]) {
          canvas.drawCircle(Offset(w * dx, h * dy), w * 0.07, Paint()..color = const Color(0xFFFFB020));
          canvas.drawCircle(Offset(w * dx - w * 0.02, h * dy - h * 0.02), w * 0.025, Paint()..color = const Color(0xFFFFF3B8));
        }
        final lid = Path()
          ..moveTo(w * 0.1, h * 0.32)
          ..quadraticBezierTo(w * 0.5, h * -0.12, w * 0.9, h * 0.32)
          ..lineTo(w * 0.86, h * 0.36)
          ..quadraticBezierTo(w * 0.5, h * 0.0, w * 0.14, h * 0.36)
          ..close();
        canvas.drawPath(lid.shift(Offset(0, -h * 0.1)), Paint()..color = const Color(0xFF8E4E22));
        final band = Paint()..color = const Color(0xFFFFC21A);
        canvas.drawRect(Rect.fromLTWH(body.left, body.top, body.width, h * 0.06), band);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(c.dx, body.top + h * 0.16), width: w * 0.14, height: h * 0.18), Radius.circular(w * 0.03)),
            band);
        for (final (x, y, k) in [(0.12, 0.2, 0.08), (0.9, 0.12, 0.06), (0.82, 0.5, 0.05)]) {
          _sparkle(canvas, Offset(w * x, h * y), w * k);
        }
    }
  }

  static void _sparkle(Canvas canvas, Offset at, double s) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4;
      final d = i.isEven ? s : s * 0.3;
      final p = at + Offset(math.cos(a) * d, math.sin(a) * d);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PackPainter old) => old.look != look;
}
