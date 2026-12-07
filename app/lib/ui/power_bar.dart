import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../progress/power_ups.dart';
import '../progress/progress.dart';
import 'glass.dart';
import 'shop_sheet.dart';
import 'type.dart';
import 'undo_button.dart';

/// The tool tray above the board while playing (frosted white), laid out like the booster
/// bars of most puzzle games: your coins with a "+" (the way into the
/// shop) on the left, and the boosters on raised round buttons on the right:
/// Undo (a plain arrow) with its price, then each power-up with how many you have, or a
/// green "+" to buy some. Special balls earned this round join the tiles.
/// Laid out at [designHeight] and scaled to fit, like the header.
class PowerBar extends StatelessWidget {
  const PowerBar({
    super.key,
    required this.progress,
    required this.items,
    required this.onUse,
    required this.onShop,
    this.armedBomb = false,
    required this.undoCost,
    required this.onUndo,
    this.freeRainbow = 0,
    this.freeLightning = 0,
    this.onSpecial,
  });

  /// Special balls earned this round, and using one ([lightning] or not).
  final int freeRainbow;
  final int freeLightning;
  final void Function({required bool lightning})? onSpecial;

  /// What an undo costs now (0 = the round's free one), or null when there
  /// is nothing to undo.
  final int? undoCost;
  final VoidCallback onUndo;

  final Progress progress;

  /// The power-ups that make sense in this round.
  final List<PowerUp> items;
  final ValueChanged<PowerUp> onUse;

  /// Opens the shop, with the power-up that was tapped (if any) picked out.
  final ValueChanged<PowerUp?> onShop;

  /// A bought bomb is armed: its tile glows.
  final bool armedBomb;

  static const designHeight = 64.0;

  /// The tray's colours: frosted white like the board, with a soft
  /// lavender lip underneath.
  static const _trayTop = Colors.white;
  static const _trayBottom = Color(0xFFF2EDFF);
  static const _trayLip = Color(0xFFD8CCFF);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxHeight / designHeight).clamp(0.5, 1.6);
        return FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: constraints.maxWidth / scale,
            height: designHeight,
            // Taps between the buttons must not drop a ball.
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              onPanStart: (_) {},
              child: Container(
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(PowerBar.designHeight / 2),
                  color: _trayLip,
                  boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 12, offset: const Offset(0, 6))],
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(PowerBar.designHeight / 2),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [_trayTop, _trayBottom],
                    ),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: ListenableBuilder(
                    listenable: progress,
                    builder: (context, _) {
                      final tiles = <Widget>[
                        _UndoTile(cost: undoCost, onPressed: onUndo),
                        if (freeRainbow > 0)
                          _SpecialTile(lightning: false, count: freeRainbow, onTap: () => onSpecial?.call(lightning: false)),
                        if (freeLightning > 0)
                          _SpecialTile(lightning: true, count: freeLightning, onTap: () => onSpecial?.call(lightning: true)),
                        for (final p in items)
                          _PowerTile(
                            item: p,
                            count: progress.stock(p),
                            armed: p == PowerUp.bomb && armedBomb,
                            onTap: () => progress.stock(p) > 0 ? onUse(p) : onShop(p),
                          ),
                      ];
                      return Row(
                        children: [
                          _CoinsButton(coins: progress.coins, onTap: () => onShop(null)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (var i = 0; i < tiles.length; i++) ...[
                                      if (i > 0) const SizedBox(width: 7),
                                      tiles[i],
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Your coins in a dark inset with a green "+": the way into the shop.
class _CoinsButton extends StatelessWidget {
  const _CoinsButton({required this.coins, required this.onTap});
  final int coins;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Shop',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.fromLTRB(3, 0, 3, 0),
          decoration: BoxDecoration(
            color: const Color(0xFFE9E2FF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFDCD1FF)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CoinIcon(size: 28),
              const SizedBox(width: 5),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 34),
                child: Text(
                  '$coins',
                  textAlign: TextAlign.center,
                  style: PopType.of(16, 1000, color: const Color(0xFF2B2340), numbers: true),
                ),
              ),
              const SizedBox(width: 5),
              const _PlusDot(size: 26),
            ],
          ),
        ),
      ),
    );
  }
}

/// A round green "+" with a white rim.
class _PlusDot extends StatelessWidget {
  const _PlusDot({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6FE38A), Color(0xFF22B455)],
        ),
        border: Border.all(color: Colors.white, width: size * 0.09),
        boxShadow: const [BoxShadow(color: Color(0x40000000), offset: Offset(0, 1.5))],
      ),
      child: Icon(Icons.add_rounded, size: size * 0.72, color: Colors.white),
    );
  }
}

/// How many you have: a pink bubble with a white rim.
class _CountDot extends StatelessWidget {
  const _CountDot({super.key, required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 21),
      height: 21,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Palette.danger,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text('$count', style: PopType.of(11.5, 1000, color: Colors.white, numbers: true)),
    );
  }
}

/// A raised round button that presses down when tapped, with something in
/// its top-right corner (a count or a "+") and an optional glow.
class _Tile extends StatefulWidget {
  const _Tile({
    required this.child,
    required this.onTap,
    this.corner,
    this.glow,
    this.tooltip,
  });

  final Widget child;
  final VoidCallback onTap;
  final Widget? corner;

  /// 0–1 pulse for a glowing tile, with its colour, or null.
  final (Color, double)? glow;
  final String? tooltip;

  static const size = 46.0;
  static const lip = 4.0;

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    const s = _Tile.size;
    const lip = _Tile.lip;
    final pressed = _down;
    final glow = widget.glow;
    Widget tile = SizedBox(
      width: s,
      height: s + lip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The tile's underside.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: s,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFD3C5FF),
                borderRadius: BorderRadius.circular(_Tile.size / 2),
                boxShadow: [
                  if (glow != null)
                    BoxShadow(
                      color: glow.$1.withValues(alpha: 0.45 + 0.45 * glow.$2),
                      blurRadius: 10 + 8 * glow.$2,
                      spreadRadius: 1,
                    ),
                ],
              ),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 70),
            left: 0,
            right: 0,
            top: pressed ? lip : 0,
            height: s,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_Tile.size / 2),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Color(0xFFF6F2FF)],
                ),
                border: Border.all(color: const Color(0xFFE6DDFF), width: 1.5),
              ),
              child: Center(child: widget.child),
            ),
          ),
          if (widget.corner case final corner?)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 70),
              right: -5,
              top: (pressed ? lip : 0) - 5,
              child: corner,
            ),
        ],
      ),
    );
    if (widget.tooltip case final message?) tile = Tooltip(message: message, child: tile);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: tile,
    );
  }
}

/// Undo: just the purple looping arrow on the tray, with its price below.
class _UndoTile extends StatefulWidget {
  const _UndoTile({required this.cost, required this.onPressed});
  final int? cost;
  final VoidCallback onPressed;

  @override
  State<_UndoTile> createState() => _UndoTileState();
}

class _UndoTileState extends State<_UndoTile> with SingleTickerProviderStateMixin {
  /// A quick backwards whirl when tapped.
  late final _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cost = widget.cost;
    final enabled = cost != null;
    return Tooltip(
      message: !enabled
          ? 'Nothing to undo yet'
          : cost == 0
              ? 'Undo your last move (free this round)'
              : 'Undo your last move for $cost coins',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (enabled) _spin.forward(from: 0);
          widget.onPressed();
        },
        child: SizedBox(
          width: 50,
          height: _Tile.size + _Tile.lip,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: enabled ? 1 : 0.4,
                child: AnimatedBuilder(
                  animation: _spin,
                  builder: (context, child) => Transform.rotate(
                    angle: -Curves.easeOutBack.transform(_spin.value) * 2 * math.pi,
                    child: child,
                  ),
                  child: const CustomPaint(size: Size.square(40), painter: RewindArrowPainter(color: undoColor)),
                ),
              ),
              if (enabled) Positioned(bottom: -9, child: UndoPrice(cost: cost, size: 0.85)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A power-up: its badge on a tile, with how many you have or a "+".
class _PowerTile extends StatefulWidget {
  const _PowerTile({required this.item, required this.count, required this.armed, required this.onTap});
  final PowerUp item;
  final int count;
  final bool armed;
  final VoidCallback onTap;

  @override
  State<_PowerTile> createState() => _PowerTileState();
}

class _PowerTileState extends State<_PowerTile> with SingleTickerProviderStateMixin {
  /// A gentle glow loop while a bought bomb is armed.
  late final _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    if (widget.armed) _glow.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_PowerTile old) {
    super.didUpdateWidget(old);
    if (widget.armed && !_glow.isAnimating) _glow.repeat(reverse: true);
    if (!widget.armed && _glow.isAnimating) _glow.reset();
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final have = widget.count > 0;
    return AnimatedBuilder(
      animation: _glow,
      builder: (context, _) => _Tile(
        tooltip: have ? '${widget.item.label}: ${widget.item.about}' : 'Buy ${widget.item.label}',
        onTap: widget.onTap,
        glow: widget.armed ? (widget.item.color, _glow.value) : null,
        corner: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
          child: have
              ? _CountDot(key: ValueKey(widget.count), count: widget.count)
              : const _PlusDot(key: ValueKey('+'), size: 21),
        ),
        child: Opacity(opacity: have ? 1 : 0.7, child: PowerUpBadge(item: widget.item, size: 36)),
      ),
    );
  }
}

/// An earned special ball on a tile: a turning rainbow ring (pops every
/// ball of the next colour) or a golden one with a bolt (pops the bottom
/// row), with how many you have.
class _SpecialTile extends StatefulWidget {
  const _SpecialTile({required this.lightning, required this.count, required this.onTap});
  final bool lightning;
  final int count;
  final VoidCallback onTap;

  @override
  State<_SpecialTile> createState() => _SpecialTileState();
}

class _SpecialTileState extends State<_SpecialTile> with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lightning = widget.lightning;
    final color = lightning ? const Color(0xFFFFB020) : const Color(0xFFB04CFF);
    return AnimatedBuilder(
      animation: _spin,
      builder: (context, _) => _Tile(
        tooltip: lightning ? 'Lightning ball: pop every ball in the bottom row' : 'Rainbow ball: pop every ball of your next colour',
        onTap: widget.onTap,
        glow: (color, 0.5 + 0.5 * math.sin(_spin.value * 2 * math.pi)),
        corner: _CountDot(count: widget.count),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.rotate(
              angle: _spin.value * math.pi * 2,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: lightning
                      ? const SweepGradient(colors: [Color(0xFFFFE14D), Color(0xFFFFA62B), Color(0xFFFFE14D)])
                      : const SweepGradient(colors: [
                          Color(0xFFFF4D6D),
                          Color(0xFFFFB020),
                          Color(0xFF7ED957),
                          Color(0xFF3FA9F5),
                          Color(0xFFB04CFF),
                          Color(0xFFFF4D6D),
                        ]),
                ),
              ),
            ),
            Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(shape: BoxShape.circle, color: lightning ? const Color(0xFF3A2D9E) : Colors.white),
              child: lightning
                  ? const Icon(Icons.bolt_rounded, color: Color(0xFFFFE14D), size: 22)
                  : const Icon(Icons.auto_awesome_rounded, color: Color(0xFFB04CFF), size: 17),
            ),
          ],
        ),
      ),
    );
  }
}
