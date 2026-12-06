import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../online/leaderboard_api.dart';
import '../online/names.dart';
import '../online/online.dart';
import '../progress/progress.dart';
import '../render/orb_sprites.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'characters.dart';
import 'glass.dart';
import 'home_screen.dart' show BubblopLogo, FloatingBalls;
import 'type.dart';

/// The first screen on a new install: the bouncing logo, balls floating up,
/// and a big friendly character who says hi with the name you type. Pick a
/// name and a character, and you're on the leaderboards.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.online,
    required this.progress,
    required this.onDone,
    required this.onTap,
    this.sprites,
  });
  final Online online;
  final Progress progress;
  final VoidCallback onDone;
  final VoidCallback onTap;
  final OrbSprites? sprites;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with TickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  late final _drift = AnimationController(vsync: this, duration: const Duration(minutes: 1))..repeat();

  @override
  void dispose() {
    _clock.dispose();
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SkyGradient(
      child: Stack(
        children: [
          Positioned.fill(child: FloatingBalls(clock: _drift, sprites: widget.sprites)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    children: [
                      Transform.scale(scale: 0.78, child: BubblopLogo(clock: _clock, sprites: widget.sprites)),
                      NameForm(
                        online: widget.online,
                        progress: widget.progress,
                        button: "Let's play!",
                        onDone: widget.onDone,
                        onTap: widget.onTap,
                        clock: _clock,
                        greeting: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Name and character, with a dice for a random name. Used on the welcome
/// screen and to change them later (Ranks → your picture).
class NameForm extends StatefulWidget {
  const NameForm({
    super.key,
    required this.online,
    required this.progress,
    required this.button,
    required this.onDone,
    required this.onTap,
    this.clock,
    this.greeting = false,
  });
  final Online online;
  final Progress progress;
  final String button;
  final VoidCallback onDone;
  final VoidCallback onTap;

  /// Makes the character bob and its rays turn (welcome screen).
  final Animation<double>? clock;

  /// Show the big character saying hi (welcome screen).
  final bool greeting;

  @override
  State<NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<NameForm> {
  final _random = math.Random();
  late final _text = TextEditingController(text: widget.online.name ?? '');
  late Character _character = Character.of(widget.online.avatar);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool _owns(Character c) => c.free || widget.progress.ownsItem(c.id);

  Future<void> _submit() async {
    final name = _text.text.trim();
    final problem = PlayerNames.problem(name);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    widget.online.setAvatar(_character.name);
    final error = name == widget.online.name && !widget.online.nameTaken ? null : await widget.online.setName(name);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (error) {
      case null:
        widget.onDone();
      case OnlineError.taken:
        setState(() => _error = 'Someone already has that name. Try another!');
      case OnlineError.badName:
        setState(() => _error = 'Please pick a different name');
      case _:
        setState(() => _error = 'Something went wrong. Try again!');
    }
  }

  /// A locked character: buy it if the coins cover it, else say how.
  Future<void> _tapLocked(Character c) async {
    final progress = widget.progress;
    if (progress.coins < c.price) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('${c.label} costs ${c.price} coins. Win levels to earn them!',
              style: PopType.of(15, 800, color: Colors.white)),
          backgroundColor: Palette.ink,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ));
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.4),
      builder: (context) => AlertDialog(
        backgroundColor: Palette.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CharacterFace(character: c, size: 110),
            const SizedBox(height: 10),
            Text(c.label, style: PopType.of(26, 1000, color: Palette.accent)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CoinIcon(size: 24),
                const SizedBox(width: 6),
                Text('${c.price} coins', style: PopType.of(19, 1000, numbers: true)),
              ],
            ),
            const SizedBox(height: 16),
            BigButton(label: 'Unlock', icon: Icons.lock_open_rounded, onPressed: () => Navigator.pop(context, true)),
            const SizedBox(height: 10),
            SoftButton(label: 'Not now', onPressed: () => Navigator.pop(context, false)),
          ],
        ),
      ),
    );
    if (yes == true && progress.buyItem(c.id, c.price)) {
      widget.onTap();
      setState(() => _character = c);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _text.text.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.greeting) ...[
          _Hello(character: _character, name: name, clock: widget.clock),
          const SizedBox(height: 10),
        ] else ...[
          PlayerAvatar(avatar: _character.name, frame: widget.progress.frame, size: 96),
          const SizedBox(height: 10),
        ],
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: BoxDecoration(
            color: Palette.card,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [BoxShadow(color: Color(0x40203A6B), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      maxLength: PlayerNames.maxLength,
                      textAlign: TextAlign.center,
                      autocorrect: false,
                      enableSuggestions: false,
                      style: PopType.of(21, 1000, color: Palette.accent),
                      onChanged: (_) => setState(() => _error = null),
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'Your player name',
                        hintStyle: PopType.of(17, 800, color: Palette.inkSoft),
                        filled: true,
                        fillColor: Palette.well,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // A random friendly name, for anyone stuck.
                  _Dice(
                    onTap: () {
                      widget.onTap();
                      setState(() {
                        _text.text = PlayerNames.random(_random);
                        _error = null;
                      });
                    },
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
                child: Text(
                  _error ?? "Everyone will see this name. Don't use your real name!",
                  textAlign: TextAlign.center,
                  style: PopType.of(12, 800, color: _error != null ? Palette.danger : Palette.inkSoft),
                ),
              ),
              Text('Choose your character', style: PopType.of(16, 1000)),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, box) {
                  const perRow = 6;
                  final tile = (box.maxWidth - 6 * (perRow - 1)) / perRow;
                  return Wrap(
                    spacing: 6,
                    runSpacing: 8,
                    children: [
                      for (final c in Character.values)
                        _CharacterTile(
                          character: c,
                          size: tile,
                          owned: _owns(c),
                          selected: c == _character,
                          onTap: () {
                            if (_owns(c)) {
                              widget.onTap();
                              setState(() => _character = c);
                            } else {
                              _tapLocked(c);
                            }
                          },
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              BigButton(
                label: _busy ? 'Saving…' : widget.button,
                icon: Icons.check_rounded,
                onPressed: () {
                  if (!_busy) _submit();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The big character, bobbing, with sun rays turning behind it and a
/// speech bubble: "Hi! I'm FizzyOtter27".
class _Hello extends StatelessWidget {
  const _Hello({required this.character, required this.name, this.clock});
  final Character character;
  final String name;
  final Animation<double>? clock;

  @override
  Widget build(BuildContext context) {
    final clock = this.clock ?? const AlwaysStoppedAnimation(0.0);
    return SizedBox(
      height: 190,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: 170,
            child: AnimatedBuilder(
              animation: clock,
              builder: (context, child) {
                final t = clock.value * math.pi * 2;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: t / 3,
                      child: CustomPaint(size: const Size.square(170), painter: _RaysPainter()),
                    ),
                    Transform.translate(
                      offset: Offset(0, -6 * math.sin(t * 3).abs()),
                      child: Transform.rotate(angle: 0.05 * math.sin(t * 3), child: child),
                    ),
                  ],
                );
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, a) =>
                    ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: child),
                child: Container(
                  key: ValueKey(character),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 5),
                    boxShadow: const [BoxShadow(color: Color(0x40203A6B), blurRadius: 16, offset: Offset(0, 6))],
                  ),
                  child: CharacterFace(character: character, size: 118),
                ),
              ),
            ),
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 70),
              child: _Bubble(text: name.isEmpty ? "Hi! What's\nyour name?" : "Hi! I'm\n$name"),
            ),
          ),
        ],
      ),
    );
  }
}

/// A white speech bubble with a tail on its left.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BubblePainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 10, 14, 12),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, style: PopType.of(17, 1000, color: Palette.ink)),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(8, 0, size.width - 8, size.height), const Radius.circular(18));
    final path = Path()
      ..addRRect(body)
      ..moveTo(12, size.height * 0.55)
      ..lineTo(0, size.height * 0.85)
      ..lineTo(22, size.height * 0.72)
      ..close();
    canvas.drawShadow(path, const Color(0xFF203A6B), 4, false);
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_BubblePainter old) => false;
}

/// Soft sun rays behind the character.
class _RaysPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()..shader = const RadialGradient(colors: [Color(0x99FFFFFF), Color(0x00FFFFFF)]).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    const n = 12;
    final paint = Paint()..color = const Color(0x40FFFFFF);
    for (var i = 0; i < n; i++) {
      final a = i * math.pi * 2 / n;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(c.dx + math.cos(a - 0.12) * r, c.dy + math.sin(a - 0.12) * r)
          ..lineTo(c.dx + math.cos(a + 0.12) * r, c.dy + math.sin(a + 0.12) * r)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => false;
}

class _Dice extends StatelessWidget {
  const _Dice({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Random name',
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Palette.buttonStart, Palette.buttonEnd],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [BoxShadow(color: Palette.buttonBase, offset: Offset(0, 3))],
            ),
            child: const Icon(Icons.casino_rounded, color: Colors.white, size: 30),
          ),
        ),
      );
}

/// One character to pick: its face, a ring when chosen, a lock and price
/// when it must be unlocked.
class _CharacterTile extends StatelessWidget {
  const _CharacterTile({
    required this.character,
    required this.size,
    required this.owned,
    required this.selected,
    required this.onTap,
  });
  final Character character;
  final double size;
  final bool owned;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: owned ? character.label : '${character.label}, ${character.price} coins',
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: size,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: selected ? Palette.accent : Colors.transparent, width: 3),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Opacity(opacity: owned ? 1 : 0.55, child: CharacterFace(character: character, size: size - 11)),
                    if (!owned)
                      Positioned(
                        right: -3,
                        bottom: -3,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: Icon(Icons.lock_rounded, size: size * 0.2, color: Palette.inkSoft),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 15,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: owned
                      ? Text(character.label, style: PopType.of(11, 900, color: Palette.inkSoft))
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CoinIcon(size: 11),
                            const SizedBox(width: 2),
                            Text('${character.price}', style: PopType.of(11, 1000, numbers: true)),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
