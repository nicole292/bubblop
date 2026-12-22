import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../online/leaderboard_api.dart';
import '../online/names.dart';
import '../online/online.dart';
import '../progress/progress.dart';
import '../render/orb_sprites.dart';
import 'avatar.dart';
import 'avatar_maker.dart';
import 'buttons.dart';
import 'character_builder.dart';
import 'glass.dart';
import 'home_screen.dart' show FloatingBalls;
import 'slow_clock.dart';
import 'type.dart';

/// The first screen on a new install, kept to one thing: your name. It
/// already has a friendly one filled in to keep or change, with your Blop
/// above it (the pencil opens the avatar options) and Save below.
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

class _WelcomeScreenState extends State<WelcomeScreen> {
  late final _clock = SlowClock(const Duration(seconds: 6));
  late final _drift = SlowClock(const Duration(minutes: 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _clock.follow(context);
    _drift.follow(context);
  }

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
                  child: NameForm(
                        online: widget.online,
                        progress: widget.progress,
                        button: 'Save',
                        onDone: widget.onDone,
                        onTap: widget.onTap,
                        clock: _clock,
                        greeting: true,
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
/// screen and to change them later (Settings, Shapes and Ranks).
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

  /// The welcome screen: a suggested name, and the character with a pencil
  /// that opens the avatar options, instead of all of them on the card.
  final bool greeting;

  @override
  State<NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<NameForm> {
  final _random = math.Random();
  late final _text = TextEditingController(text: widget.online.name ?? (widget.greeting ? PlayerNames.random(_random) : ''));
  late AvatarLook _look = AvatarLook.parse(widget.online.avatar);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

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
    widget.online.setAvatar(_look.encode());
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

  /// All the avatar options, in a card of their own.
  Future<void> _editLook() async {
    widget.onTap();
    final look = await showDialog<AvatarLook>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.45),
      builder: (context) => _LookEditor(look: _look, progress: widget.progress, onTap: widget.onTap),
    );
    if (look != null && mounted) setState(() => _look = look);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.greeting) ...[
          _EditableBlop(look: _look, clock: widget.clock, onEdit: _editLook),
          const SizedBox(height: 14),
        ] else ...[
          PlayerAvatar(avatar: _look.encode(), size: 110),
          const SizedBox(height: 10),
        ],
        Container(
          // The editor is on a card already.
          padding: widget.greeting ? const EdgeInsets.fromLTRB(16, 18, 16, 16) : EdgeInsets.zero,
          decoration: widget.greeting
              ? BoxDecoration(
                  color: Palette.card,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [BoxShadow(color: Color(0x40203A6B), blurRadius: 24, offset: Offset(0, 10))],
                )
              : null,
          child: Column(
            children: [
              if (widget.greeting) ...[
                Text('Your player name', style: PopType.of(18, 1000)),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      maxLength: PlayerNames.maxLength,
                      textAlign: TextAlign.center,
                      autocorrect: false,
                      enableSuggestions: false,
                      // Smaller for a long name, so all of it shows.
                      style: PopType.of(_text.text.length > 11 ? 16 : (_text.text.length > 8 ? 18 : 21), 1000, color: Palette.accent),
                      onChanged: (_) => setState(() => _error = null),
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'Your player name',
                        hintStyle: PopType.of(17, 800, color: Palette.inkSoft),
                        filled: true,
                        fillColor: Palette.well,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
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
                padding: EdgeInsets.fromLTRB(4, 8, 4, widget.greeting ? 16 : 10),
                child: Text(
                  _error ?? "Everyone will see this name. Don't use your real name!",
                  textAlign: TextAlign.center,
                  style: PopType.of(12, 800, color: _error != null ? Palette.danger : Palette.inkSoft),
                ),
              ),
              if (!widget.greeting) ...[
                Text('Dress up your Blop', style: PopType.of(16, 1000)),
                const SizedBox(height: 8),
                CharacterBuilder(
                  look: _look,
                  progress: widget.progress,
                  onTap: widget.onTap,
                  onChanged: (look) => setState(() => _look = look),
                ),
                const SizedBox(height: 16),
              ],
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

/// Your Blop, bobbing in front of slowly turning rays, with a pencil to
/// change how it looks. Tapping anywhere on it works too.
class _EditableBlop extends StatelessWidget {
  const _EditableBlop({required this.look, required this.onEdit, this.clock});
  final AvatarLook look;
  final VoidCallback onEdit;
  final Animation<double>? clock;

  @override
  Widget build(BuildContext context) {
    final clock = this.clock ?? const AlwaysStoppedAnimation(0.0);
    return Semantics(
      button: true,
      label: 'Edit your avatar',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onEdit,
        child: SizedBox.square(
          dimension: 210,
          child: AnimatedBuilder(
            animation: clock,
            builder: (context, child) {
              final t = clock.value * math.pi * 2;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(angle: t / 12, child: CustomPaint(size: const Size.square(210), painter: _RaysPainter())),
                  Transform.translate(offset: Offset(0, -5 * math.sin(t * 2).abs()), child: child),
                ],
              );
            },
            child: SizedBox.square(
              dimension: 156,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 5),
                      boxShadow: const [BoxShadow(color: Color(0x40203A6B), blurRadius: 16, offset: Offset(0, 6))],
                    ),
                    child: AvatarFace(look: look, size: 146),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Palette.buttonStart, Palette.buttonEnd],
                        ),
                        border: Border.all(color: Colors.white, width: 3.5),
                        boxShadow: const [BoxShadow(color: Color(0x40203A6B), blurRadius: 8, offset: Offset(0, 3))],
                      ),
                      child: const Icon(Icons.edit_rounded, color: Colors.white, size: 24),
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

/// The avatar options with a big preview, opened by the pencil. Done keeps
/// the look.
class _LookEditor extends StatefulWidget {
  const _LookEditor({required this.look, required this.progress, required this.onTap});
  final AvatarLook look;
  final Progress progress;
  final VoidCallback onTap;

  @override
  State<_LookEditor> createState() => _LookEditorState();
}

class _LookEditorState extends State<_LookEditor> {
  late AvatarLook _look = widget.look;

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(14),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 390),
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
          decoration: BoxDecoration(
            color: Palette.card,
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('YOUR BLOP', style: PopType.panelTitle),
                const SizedBox(height: 8),
                PlayerAvatar(avatar: _look.encode(), size: 116),
                const SizedBox(height: 10),
                CharacterBuilder(
                  look: _look,
                  progress: widget.progress,
                  onTap: widget.onTap,
                  onChanged: (look) => setState(() => _look = look),
                ),
                const SizedBox(height: 14),
                BigButton(label: 'Done', icon: Icons.check_rounded, onPressed: () => Navigator.pop(context, _look)),
              ],
            ),
          ),
        ),
      );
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
