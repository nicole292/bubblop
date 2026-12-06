import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../online/leaderboard_api.dart';
import '../online/online.dart';
import '../progress/daily.dart';
import '../progress/extras.dart';
import '../progress/progress.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'glass.dart';
import 'type.dart';
import 'welcome_screen.dart';

/// Everyone who plays, ranked: this week's points (top 10 win coins every
/// Monday), all stars, and the best Classic score. The top three stand on a
/// podium; your own place is pinned at the bottom with who to beat next.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({
    super.key,
    required this.online,
    required this.progress,
    required this.onBack,
    required this.onTap,
  });
  final Online online;
  final Progress progress;
  final VoidCallback onBack;
  final VoidCallback onTap;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  Board _board = Board.week;
  Future<(List<BoardEntry>, MyRank)>? _load;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final online = widget.online;
    if (!online.available) return;
    final board = _board;
    setState(() {
      _load = () async {
        // Send the latest numbers first, so your own row is up to date.
        await online.syncNow();
        return (await online.top(board), await online.myRank(board));
      }();
    });
  }

  @override
  Widget build(BuildContext context) {
    final online = widget.online;
    return SkyGradient(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  GlassBackButton(onPressed: widget.onBack),
                  Expanded(
                    child: Text('Ranks', textAlign: TextAlign.center, style: PopType.of(26, 1000, color: Colors.white)),
                  ),
                  // Your picture: change name or picture.
                  Semantics(
                    button: true,
                    label: 'Your profile',
                    child: GestureDetector(
                      onTap: () async {
                        widget.onTap();
                        await showProfile(context, online: online, progress: widget.progress, onTap: widget.onTap);
                        _reload();
                      },
                      child: ListenableBuilder(
                        listenable: Listenable.merge([online, widget.progress]),
                        builder: (context, _) =>
                            PlayerAvatar(avatar: online.avatar, frame: widget.progress.frame, size: 48),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 455),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        _Tabs(
                          value: _board,
                          onChanged: (b) {
                            widget.onTap();
                            _board = b;
                            _reload();
                          },
                        ),
                        const SizedBox(height: 10),
                        Expanded(child: online.available ? _boardView() : _comingSoon()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _comingSoon() => Align(
        alignment: Alignment.topCenter,
        child: _Card(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.emoji_events_rounded, color: Palette.gold, size: 48),
              const SizedBox(height: 6),
              Text('Leaderboards are coming soon!', textAlign: TextAlign.center, style: PopType.of(20, 1000)),
              const SizedBox(height: 6),
              Text(
                'Your name ${widget.online.name ?? ''} is saved. Keep playing to be ready!',
                textAlign: TextAlign.center,
                style: PopType.of(14, 800, color: Palette.inkSoft),
              ),
            ],
          ),
        ),
      );

  Widget _boardView() {
    return FutureBuilder<(List<BoardEntry>, MyRank)>(
      future: _load,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(color: Colors.white));
        }
        if (snap.hasError || !snap.hasData) {
          return Align(
            alignment: Alignment.topCenter,
            child: _Card(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wifi_off_rounded, color: Palette.inkSoft, size: 40),
                  const SizedBox(height: 6),
                  Text("Can't reach the leaderboard", style: PopType.of(18, 1000)),
                  Text('Check your internet and try again.', style: PopType.of(14, 800, color: Palette.inkSoft)),
                  const SizedBox(height: 12),
                  SoftButton(label: 'Try again', icon: Icons.refresh_rounded, onPressed: _reload),
                ],
              ),
            ),
          );
        }
        final (entries, me) = snap.data!;
        final myName = widget.online.name;
        final podium = entries.take(3).toList();
        final rest = entries.skip(3).toList();
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  if (_board == Board.week) const _PrizeBanner(),
                  if (entries.isEmpty)
                    _Card(
                      child: Text('No one yet. Be the first!', textAlign: TextAlign.center, style: PopType.of(18, 1000)),
                    )
                  else
                    _Podium(entries: podium, board: _board, me: myName, onLongPress: _report),
                  for (final e in rest)
                    _Row(entry: e, board: _board, mine: e.name == myName, onLongPress: () => _report(e)),
                ],
              ),
            ),
            _MyBar(me: me, board: _board, online: widget.online, progress: widget.progress),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  /// Long-press a name to report it as unkind.
  Future<void> _report(BoardEntry e) async {
    if (e.name == widget.online.name) return;
    final yes = await showDialog<bool>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.4),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: _Card(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Report name?', style: PopType.of(22, 1000)),
              const SizedBox(height: 6),
              Text(
                'Is "${e.name}" rude or unkind? We\'ll hide it and check it.',
                textAlign: TextAlign.center,
                style: PopType.of(15, 800, color: Palette.inkSoft),
              ),
              const SizedBox(height: 16),
              BigButton(label: 'Report', icon: Icons.flag_rounded, onPressed: () => Navigator.pop(context, true)),
              const SizedBox(height: 10),
              SoftButton(label: 'Cancel', onPressed: () => Navigator.pop(context, false)),
            ],
          ),
        ),
      ),
    );
    if (yes != true) return;
    try {
      await widget.online.report(e.name);
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Thanks! We\'ll check it.', style: PopType.of(15, 800, color: Colors.white)),
        backgroundColor: Palette.ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ));
  }
}

String _formatted(int n) {
  final s = '$n';
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: child,
      );
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.value, required this.onChanged});
  final Board value;
  final ValueChanged<Board> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: glass(22),
      child: Row(
        children: [
          for (final b in Board.values)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(b),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: b == value ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    b.label,
                    style: PopType.of(15, 1000, color: b == value ? Palette.accent : Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Top 10 win coins every Monday", with the prizes and days left.
class _PrizeBanner extends StatelessWidget {
  const _PrizeBanner();

  @override
  Widget build(BuildContext context) {
    final days = 7 - (dayNumber(DateTime.now()) + 3) % 7;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFFF1C9), Color(0xFFFFE08A)]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0A000), width: 2),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('Top 10 win coins every Monday!', style: PopType.of(15, 1000, color: const Color(0xFF7A4A00))),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (place, coins) in const [('1st', 500), ('2nd', 300), ('3rd', 200), ('4–10th', 100)]) ...[
                  Text(place, style: PopType.of(13, 900, color: const Color(0xFF7A4A00))),
                  const SizedBox(width: 3),
                  const CoinIcon(size: 15),
                  Text('$coins', style: PopType.of(13, 1000, color: const Color(0xFF7A4A00), numbers: true)),
                  const SizedBox(width: 10),
                ],
              ],
            ),
          ),
          Text(
            days == 1 ? 'Ends tonight' : 'Ends in $days days',
            style: PopType.of(12, 900, color: const Color(0xB37A4A00)),
          ),
        ],
      ),
    );
  }
}

const _medals = [Color(0xFFFFC21A), Color(0xFFB8C4D6), Color(0xFFE09155)];

/// The top three on blocks: first in the middle and tallest.
class _Podium extends StatelessWidget {
  const _Podium({required this.entries, required this.board, required this.me, required this.onLongPress});
  final List<BoardEntry> entries;
  final Board board;
  final String? me;
  final ValueChanged<BoardEntry> onLongPress;

  @override
  Widget build(BuildContext context) {
    Widget spot(int i, double block) {
      if (i >= entries.length) return const Expanded(child: SizedBox());
      final e = entries[i];
      final medal = _medals[i];
      return Expanded(
        child: GestureDetector(
          onLongPress: () => onLongPress(e),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (i == 0) const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFC21A), size: 30),
              PlayerAvatar(avatar: e.avatar, frame: NameFrame.byName(e.frame), size: i == 0 ? 76 : 62),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  e.name,
                  style: PopType.of(14, 1000, color: e.name == me ? const Color(0xFFFFF3B8) : Colors.white),
                ),
              ),
              Text(_formatted(e.value), style: PopType.of(13, 900, color: const Color(0xE6FFFFFF), numbers: true)),
              const SizedBox(height: 6),
              Container(
                height: block,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color.lerp(medal, Colors.white, 0.35)!, medal],
                  ),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                ),
                alignment: Alignment.center,
                child: Text('${i + 1}', style: PopType.of(30, 1000, color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: SizedBox(
        height: 236,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [spot(1, 62), spot(0, 86), spot(2, 46)],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry, required this.board, required this.mine, required this.onLongPress});
  final BoardEntry entry;
  final Board board;
  final bool mine;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 6, 16, 6),
        decoration: BoxDecoration(
          color: mine ? const Color(0xFFFFF6D6) : Palette.card,
          borderRadius: BorderRadius.circular(20),
          border: mine ? Border.all(color: Palette.gold, width: 2) : null,
          boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text('${entry.rank}', style: PopType.of(17, 1000, color: Palette.inkSoft, numbers: true)),
            ),
            PlayerAvatar(avatar: entry.avatar, frame: NameFrame.byName(entry.frame), size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Text(entry.name, overflow: TextOverflow.ellipsis, style: PopType.of(16, 1000)),
            ),
            Text(_formatted(entry.value), style: PopType.of(16, 1000, color: Palette.accent, numbers: true)),
          ],
        ),
      ),
    );
  }
}

/// Your place, always in view, and who to beat next.
class _MyBar extends StatelessWidget {
  const _MyBar({required this.me, required this.board, required this.online, required this.progress});
  final MyRank me;
  final Board board;
  final Online online;
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final rank = me.rank;
    final ahead = me.aheadName;
    final gap = (me.aheadValue ?? 0) - me.value;
    final note = rank == null
        ? switch (board) {
            Board.week => 'Win a level to get on this week\'s board!',
            Board.stars => 'Win levels to earn stars!',
            Board.classic => 'Play Classic to get on this board!',
          }
        : rank == 1
            ? 'You\'re in first place!'
            : ahead != null
                ? '+${_formatted(gap + 1)} to pass $ahead'
                : '';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6D6),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Palette.gold, width: 2.5),
        boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(rank == null ? '–' : '#$rank', style: PopType.of(18, 1000, numbers: true)),
            ),
          ),
          PlayerAvatar(avatar: online.avatar, frame: progress.frame, size: 46),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(online.name ?? 'You', overflow: TextOverflow.ellipsis, style: PopType.of(16, 1000)),
                if (note.isNotEmpty)
                  Text(note, maxLines: 2, style: PopType.of(12, 800, color: Palette.inkSoft)),
              ],
            ),
          ),
          if (rank != null)
            Text(_formatted(me.value), style: PopType.of(16, 1000, color: Palette.accent, numbers: true)),
        ],
      ),
    );
  }
}

/// Change your name or picture, or take your name off the leaderboards.
Future<void> showProfile(BuildContext context, {required Online online, required Progress progress, required VoidCallback onTap}) {
  return showDialog<void>(
    context: context,
    barrierColor: Palette.scrim.withValues(alpha: 0.45),
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          child: _Card(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: Palette.inkSoft),
                  ),
                ),
                NameForm(
                  online: online,
                  progress: progress,
                  button: 'Save',
                  onDone: () => Navigator.pop(context),
                  onTap: onTap,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text('Delete your name?', style: PopType.of(20, 1000)),
                        content: Text(
                          'This takes you off the leaderboards. Your levels and coins stay.',
                          style: PopType.of(15, 800, color: Palette.inkSoft),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                        ],
                      ),
                    );
                    if (yes != true) return;
                    await online.deleteMe();
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Text('Delete my name', style: PopType.of(13, 900, color: Palette.inkSoft)),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
