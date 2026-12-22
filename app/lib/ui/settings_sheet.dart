import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';
import '../game/palette.dart';
import '../online/online.dart';
import '../progress/progress.dart';
import '../services/links.dart';
import '../services/settings.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'leaderboard_screen.dart' show showProfile;
import 'light_line.dart';
import 'type.dart';

/// Settings, opened from the gear on the home screen: your profile, sound,
/// look, help and contact, privacy, and deleting everything.
///
/// [onErased] is called once the player's data is deleted.
Future<void> showSettingsSheet(
  BuildContext context, {
  required Settings settings,
  required Online online,
  required Progress progress,
  required VoidCallback onTap,
  required VoidCallback onHowToPlay,
  required VoidCallback onErased,
}) =>
    showDialog<void>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.4),
      builder: (context) => _SettingsSheet(
        settings: settings,
        online: online,
        progress: progress,
        onTap: onTap,
        onHowToPlay: onHowToPlay,
        onErased: onErased,
      ),
    );

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({
    required this.settings,
    required this.online,
    required this.progress,
    required this.onTap,
    required this.onHowToPlay,
    required this.onErased,
  });
  final Settings settings;
  final Online online;
  final Progress progress;
  final VoidCallback onTap;
  final VoidCallback onHowToPlay;
  final VoidCallback onErased;

  /// Opens the player's email app, or shows the address when there is none.
  Future<void> _email(BuildContext context, Uri uri) async {
    onTap();
    if (await Links.open(uri) || !context.mounted) return;
    unawaited(Clipboard.setData(const ClipboardData(text: AppInfo.email)));
    await _notice(context, title: 'EMAIL US', text: 'Write to us at\n${AppInfo.email}\n\nThe address is copied, ready to paste.');
  }

  Future<void> _privacy(BuildContext context) async {
    onTap();
    if (await Links.open(AppInfo.privacyPolicy) || !context.mounted) return;
    await _notice(context, title: 'PRIVACY POLICY', text: 'You can read it at\n${AppInfo.privacyPolicy}');
  }

  Future<void> _delete(BuildContext context) async {
    onTap();
    final yes = await _confirmDelete(context);
    if (yes != true || !context.mounted) return;
    if (!await online.eraseAll()) {
      if (!context.mounted) return;
      await _notice(
        context,
        title: 'NO INTERNET',
        text: 'Nothing was deleted. Your name is also on Ranks, so please try again when you are online.',
      );
      return;
    }
    progress.eraseAll();
    settings.eraseAll();
    if (context.mounted) Navigator.pop(context);
    onErased();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Palette.edge, width: 1.2),
          boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Stays put while the rest scrolls.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
              child: Row(
                children: [
                  const SizedBox(width: 36),
                  Expanded(child: Text('SETTINGS', textAlign: TextAlign.center, style: PopType.panelTitle)),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: Palette.inkSoft),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListenableBuilder(
                listenable: Listenable.merge([settings, online]),
                builder: (context, _) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _sections(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _sections(BuildContext context) => [
        _ProfileRow(
          online: online,
          onPressed: () {
            onTap();
            showProfile(context, online: online, progress: progress, onTap: onTap);
          },
        ),
        _Section('Sound', [
          ToggleRow(icon: Icons.volume_up_rounded, label: 'Sound', value: settings.sound, onChanged: (v) => settings.sound = v),
          ToggleRow(icon: Icons.music_note_rounded, label: 'Music', value: settings.music, onChanged: (v) => settings.music = v),
          ToggleRow(icon: Icons.vibration_rounded, label: 'Vibration', value: settings.haptics, onChanged: (v) => settings.haptics = v),
        ]),
        _Section('Look', [
          ToggleRow(icon: Icons.emoji_emotions_rounded, label: 'Faces', value: settings.faces, onChanged: (v) => settings.faces = v),
          ThemeRow(value: settings.theme, onChanged: (v) => settings.theme = v),
          LightLine(settings: settings),
        ]),
        _Section('Help', [
          _LinkRow(
            icon: Icons.school_rounded,
            label: 'How to play',
            onPressed: () {
              Navigator.pop(context);
              onHowToPlay();
            },
          ),
          _LinkRow(
            icon: Icons.mail_rounded,
            label: 'Contact us',
            note: AppInfo.email,
            onPressed: () => _email(context, Links.email(subject: 'Hello')),
          ),
          _LinkRow(
            icon: Icons.bug_report_rounded,
            label: 'Report a problem',
            onPressed: () => _email(
              context,
              Links.email(subject: 'Problem', body: 'What happened?\n\n\nWhat were you doing just before?\n\n\nYour phone model:\n'),
            ),
          ),
        ]),
        _Section('Privacy and legal', [
          _LinkRow(icon: Icons.shield_rounded, label: 'Privacy policy', onPressed: () => _privacy(context)),
          _LinkRow(
            icon: Icons.description_rounded,
            label: 'Licences',
            onPressed: () {
              onTap();
              showLicensePage(
                context: context,
                applicationName: AppInfo.name,
                applicationVersion: AppInfo.version,
                applicationLegalese: '© 2026 ${AppInfo.studio}',
              );
            },
          ),
          _LinkRow(
            icon: Icons.delete_forever_rounded,
            label: 'Delete my data',
            color: Palette.danger,
            onPressed: () => _delete(context),
          ),
        ]),
        const SizedBox(height: 14),
        Text(
          '${AppInfo.name} ${AppInfo.version} (${AppInfo.build})\n© 2026 ${AppInfo.studio}',
          textAlign: TextAlign.center,
          style: PopType.of(12, 800, color: Palette.inkSoft),
        ),
      ];
}

/// Who you are, and the button to change your name and Blop.
class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.online, required this.onPressed});
  final Online online;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Edit your name and avatar',
        child: Material(
          color: Palette.well,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
              child: Row(
                children: [
                  PlayerAvatar(avatar: online.avatar, size: 58),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(online.name ?? 'Choose a name', style: PopType.of(18, 1000)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Palette.buttonStart, Palette.buttonEnd]),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [BoxShadow(color: Palette.buttonBase, offset: Offset(0, 3))],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.edit_rounded, color: Colors.white, size: 16),
                        const SizedBox(width: 4),
                        Text('Edit', style: PopType.of(14, 1000, color: Colors.white)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

/// A small heading over a group of rows.
class _Section extends StatelessWidget {
  const _Section(this.title, this.rows);
  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
              child: Text(title, style: PopType.of(14, 1000, color: Palette.inkSoft)),
            ),
            Material(
              color: Palette.well,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Column(children: rows),
              ),
            ),
          ],
        ),
      );
}

/// A row that opens something, in line with [ToggleRow].
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.label, this.note, this.color, required this.onPressed});
  final IconData icon;
  final String label;

  /// A smaller second line.
  final String? note;
  final Color? color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Icon(icon, color: color ?? Palette.ink),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: PopType.of(17, 800, color: color ?? Palette.ink)),
                        if (note case final note?)
                          FittedBox(fit: BoxFit.scaleDown, child: Text(note, style: PopType.of(13, 800, color: Palette.inkSoft))),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: color ?? Palette.inkSoft),
                ],
              ),
            ),
          ),
        ),
      );
}

/// A small card on top of Settings.
Future<T?> _card<T>(BuildContext context, {required String title, required String text, required List<Widget> Function(BuildContext) buttons}) =>
    showDialog<T>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.4),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          width: 320,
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
                Text(title, textAlign: TextAlign.center, style: PopType.panelTitle),
                const SizedBox(height: 12),
                Text(text, textAlign: TextAlign.center, style: PopType.of(16, 800)),
                const SizedBox(height: 18),
                ...buttons(context),
              ],
            ),
          ),
        ),
      ),
    );

Future<void> _notice(BuildContext context, {required String title, required String text}) => _card<void>(
      context,
      title: title,
      text: text,
      buttons: (context) => [BigButton(label: 'OK', onPressed: () => Navigator.pop(context))],
    );

/// Asks before deleting: keeping everything is the big button.
Future<bool?> _confirmDelete(BuildContext context) => _card<bool>(
      context,
      title: 'DELETE MY DATA?',
      text: 'Your name, avatar, levels, stars, coins and everything you unlocked will be gone, here and on Ranks.\n\nThis can\'t be undone.',
      buttons: (context) => [
        BigButton(label: 'Keep playing', onPressed: () => Navigator.pop(context, false)),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text('Delete everything', style: PopType.of(16, 1000, color: Palette.danger)),
        ),
      ],
    );
