import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../online/leaderboard_api.dart';
import '../online/names.dart';
import '../online/online.dart';
import '../progress/progress.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'glass.dart';
import 'type.dart';

/// The first screen on a new install: pick a player name and a picture, so
/// you can compete with everyone on the leaderboards.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.online, required this.progress, required this.onDone, required this.onTap});
  final Online online;
  final Progress progress;
  final VoidCallback onDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SkyGradient(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                children: [
                  Text('Welcome to', style: PopType.of(20, 900, color: Colors.white)),
                  Text('Bubblop!', style: PopType.of(44, 1000, color: Colors.white)),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                    decoration: BoxDecoration(
                      color: Palette.card,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
                    ),
                    child: NameForm(online: online, progress: progress, button: "Let's play!", onDone: onDone, onTap: onTap),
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

/// Name and picture, with a dice for a random name. Used on the welcome
/// screen and to change them later.
class NameForm extends StatefulWidget {
  const NameForm({
    super.key,
    required this.online,
    required this.progress,
    required this.button,
    required this.onDone,
    required this.onTap,
  });
  final Online online;
  final Progress progress;
  final String button;
  final VoidCallback onDone;
  final VoidCallback onTap;

  @override
  State<NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<NameForm> {
  final _random = math.Random();
  late final _text = TextEditingController(text: widget.online.name ?? '');
  late String _avatar = widget.online.avatar;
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
    widget.online.setAvatar(_avatar);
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

  @override
  Widget build(BuildContext context) {
    final choices = avatarChoices(widget.progress.owns);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PlayerAvatar(avatar: _avatar, frame: widget.progress.frame, size: 84),
        const SizedBox(height: 10),
        Text('Pick your player name', style: PopType.of(18, 1000)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _text,
                maxLength: PlayerNames.maxLength,
                textAlign: TextAlign.center,
                autocorrect: false,
                enableSuggestions: false,
                style: PopType.of(20, 1000),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Your name',
                  hintStyle: PopType.of(18, 800, color: Palette.inkSoft),
                  filled: true,
                  fillColor: Palette.well,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // A random friendly name, for anyone stuck.
            Semantics(
              button: true,
              label: 'Random name',
              child: GestureDetector(
                onTap: () {
                  widget.onTap();
                  setState(() {
                    _text.text = PlayerNames.random(_random);
                    _error = null;
                  });
                },
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Palette.accent,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [BoxShadow(color: Color(0xFF5A3FD6), offset: Offset(0, 3))],
                  ),
                  child: const Icon(Icons.casino_rounded, color: Colors.white, size: 28),
                ),
              ),
            ),
          ],
        ),
        SizedBox(
          height: 38,
          child: Center(
            child: Text(
              _error ?? "Everyone will see this name.\nDon't use your real name!",
              textAlign: TextAlign.center,
              style: PopType.of(12, 800, color: _error != null ? Palette.danger : Palette.inkSoft),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text('Pick your picture', style: PopType.of(15, 900, color: Palette.inkSoft)),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final s in choices)
              GestureDetector(
                onTap: () {
                  widget.onTap();
                  setState(() => _avatar = s.name);
                },
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: s.name == _avatar ? Palette.accent : Colors.transparent, width: 3),
                  ),
                  child: PlayerAvatar(avatar: s.name, size: 46),
                ),
              ),
          ],
        ),
        if (choices.length <= 5) ...[
          const SizedBox(height: 6),
          Text('Unlock shapes to get more pictures', style: PopType.of(12, 800, color: Palette.inkSoft)),
        ],
        const SizedBox(height: 16),
        BigButton(
          label: _busy ? 'Saving…' : widget.button,
          icon: Icons.check_rounded,
          onPressed: () {
            if (!_busy) _submit();
          },
        ),
      ],
    );
  }
}
