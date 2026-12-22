import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../services/settings.dart';
import 'buttons.dart';
import 'light_line.dart';
import 'type.dart';

/// Pause card: resume, restart, settings, how to play, home.
class PauseMenu extends StatelessWidget {
  const PauseMenu({
    super.key,
    required this.settings,
    required this.onResume,
    required this.onRestart,
    required this.onHowToPlay,
    required this.onHome,
  });

  final Settings settings;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onHowToPlay;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Palette.scrim.withValues(alpha: 0.4),
      child: SafeArea(
        child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.85, end: 1),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          builder: (context, s, child) => Transform.scale(scale: s, child: child),
          child: Container(
            width: 310,
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
            decoration: BoxDecoration(
              color: Palette.card,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Palette.edge, width: 1.2),
              boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
            ),
            child: ListenableBuilder(
              listenable: settings,
              // Scrolls on a small phone.
              builder: (context, _) => SingleChildScrollView(
                child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('PAUSED', style: PopType.panelTitle),
                  const SizedBox(height: 16),
                  BigButton(label: 'Resume', icon: Icons.play_arrow_rounded, onPressed: onResume),
                  const SizedBox(height: 12),
                  ToggleRow(
                    icon: Icons.volume_up_rounded,
                    label: 'Sound',
                    value: settings.sound,
                    onChanged: (v) => settings.sound = v,
                  ),
                  ToggleRow(
                    icon: Icons.music_note_rounded,
                    label: 'Music',
                    value: settings.music,
                    onChanged: (v) => settings.music = v,
                  ),
                  ToggleRow(
                    icon: Icons.vibration_rounded,
                    label: 'Vibration',
                    value: settings.haptics,
                    onChanged: (v) => settings.haptics = v,
                  ),
                  ToggleRow(
                    icon: Icons.emoji_emotions_rounded,
                    label: 'Faces',
                    value: settings.faces,
                    onChanged: (v) => settings.faces = v,
                  ),
                  ThemeRow(value: settings.theme, onChanged: (v) => settings.theme = v),
                  LightLine(settings: settings, words: false),
                  const SizedBox(height: 10),
                  SoftButton(label: 'Restart', icon: Icons.refresh_rounded, onPressed: onRestart),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: SoftButton(label: 'How to play', onPressed: onHowToPlay)),
                      const SizedBox(width: 10),
                      Expanded(child: SoftButton(label: 'Home', icon: Icons.home_rounded, onPressed: onHome)),
                    ],
                  ),
                ],
                ),
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}
