import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../online/leaderboard_api.dart';
import '../online/online.dart';
import '../progress/daily.dart';
import '../progress/extras.dart';
import '../progress/medals.dart';
import '../progress/progress.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'glass.dart';
import 'medal_badge.dart';
import 'type.dart';
import 'welcome_screen.dart';

/// Everyone who plays, ranked on three boards: this week's points (top 10
/// win coins every Monday), all stars, and medal points (with your medal
/// case). You're at the top; the top three stand on a podium; tap anyone for
/// their card; your place is pinned at the bottom with who to beat next.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({
    super.key,
    required this.online,
    required this.progress,
    required this.onBack,
    required this.onTap,
    this.onMedals,
  });
  final Online online;
  final Progress progress;
  final VoidCallback onBack;
  final VoidCallback onTap;

  /// Opens the Medals screen.
  final VoidCallback? onMedals;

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
    final board = _board;
    setState(() {
      _load = () async {
        // Send the latest numbers first, so your own row is up to date.
        await online.syncNow();
        return online.standings(board);
      }();
    });
  }

  Future<void> _editProfile() async {
    widget.onTap();
    await showProfile(context, online: widget.online, progress: widget.progress, onTap: widget.onTap);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD23F), size: 28),
                        const SizedBox(width: 6),
                        Text('RANKS', style: PopType.of(26, 1000, color: Colors.white, spacing: 1)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            const SizedBox(height: 10),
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
                        Expanded(child: _boardView()),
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

  /// You, at the top of the list (it scrolls away to make room), and on
  /// the Medals board your medal case.
  Widget _me() => ListenableBuilder(
    listenable: Listenable.merge([widget.online, widget.progress]),
    builder: (context, _) => Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _MeCard(online: widget.online, progress: widget.progress, onEdit: _editProfile),
        ),
        if (_board == Board.medals)
          _MedalCase(progress: widget.progress, onOpen: widget.onMedals),
      ],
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
                  _me(),
                  if (_board == Board.week && widget.online.available) const _PrizeBanner(),
                  if (entries.any((e) => e.bot)) const _CrewNote(),
                  if (entries.isEmpty)
                    _Card(
                      child: Text('No one yet. Be the first!', textAlign: TextAlign.center, style: PopType.of(18, 1000)),
                    )
                  else
                    _Podium(entries: podium, me: myName, onOpen: _open),
                  for (final e in rest) _Row(entry: e, mine: !e.bot && e.name == myName, onOpen: () => _open(e)),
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

  /// A player's card: their character, medals and numbers.
  void _open(BoardEntry e) {
    widget.onTap();
    final mine = !e.bot && e.name == widget.online.name;
    showDialog<void>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.45),
      builder: (context) => _PlayerCard(
        entry: e,
        board: _board,
        onReport: mine || e.bot
            ? null
            : () {
                Navigator.pop(context);
                _report(e);
              },
      ),
    );
  }

  /// Report a name as unkind.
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
      ..showSnackBar(
        SnackBar(
          content: Text('Thanks! We\'ll check it.', style: PopType.of(15, 800, color: Colors.white)),
          backgroundColor: Palette.ink,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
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

/// You, at the top: your Blop, name, stars and medal points. Tap to change
/// your name or Blop.
class _MeCard extends StatelessWidget {
  const _MeCard({required this.online, required this.progress, required this.onEdit});
  final Online online;
  final Progress progress;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    Widget chip(IconData icon, Color color, String text) => Container(
          padding: const EdgeInsets.fromLTRB(6, 3, 9, 3),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 3),
              Text(text, style: PopType.of(13, 1000, color: Colors.white, numbers: true)),
            ],
          ),
        );
    return Semantics(
      button: true,
      label: 'Your profile',
      child: GestureDetector(
        onTap: onEdit,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFA68BFF), Color(0xFF7B5CFF), Color(0xFF6A4BE0)]),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
            boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Row(
            children: [
              PlayerAvatar(avatar: online.avatar, frame: progress.frame, size: 66),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(online.name ?? 'You', overflow: TextOverflow.ellipsis, style: PopType.of(20, 1000, color: Colors.white)),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        chip(Icons.star_rounded, const Color(0xFFFFE27A), _formatted(progress.totalStars)),
                        chip(Icons.military_tech_rounded, const Color(0xFFFFB8D6), '${progress.medalPoints}'),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Color(0x332A1F80), blurRadius: 6, offset: Offset(0, 2))],
                ),
                child: const Icon(Icons.brush_rounded, color: Palette.accent, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Your medal case: every medal (the ones still to win are locked), what
/// each tier is worth, and a tap for all your medals.
class _MedalCase extends StatelessWidget {
  const _MedalCase({required this.progress, this.onOpen});
  final Progress progress;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final medals = progress.medals;
    final won = medals.values.where((t) => t != MedalTier.none).length;
    return Semantics(
      button: true,
      label: 'My medals, $won of ${MedalKind.values.length}',
      child: GestureDetector(
        onTap: onOpen,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: Palette.card,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text('MY MEDALS', style: PopType.of(13, 1000, color: Palette.accent, spacing: 1.2)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Palette.well, borderRadius: BorderRadius.circular(10)),
                    child: Text('$won/${MedalKind.values.length}', style: PopType.of(12, 1000, color: Palette.inkSoft, numbers: true)),
                  ),
                  const Spacer(),
                  if (onOpen != null) ...[
                    Text('See all', style: PopType.of(12, 1000, color: Palette.inkSoft)),
                    Icon(Icons.chevron_right_rounded, size: 18, color: Palette.inkSoft),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, box) {
                  final size = math.min(52.0, (box.maxWidth - 5 * 6) / 6);
                  return Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final k in MedalKind.values)
                        Tooltip(
                          message: '${k.title}: ${medals[k]!.label}',
                          child: MedalBadge(kind: k, tier: medals[k]!, size: size, ribbon: false),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final t in MedalTier.values.skip(1)) ...[
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: t.color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 3),
                      Text('${t.label} ${t.points} pt${t.points == 1 ? '' : 's'}', style: PopType.of(12, 900, color: Palette.inkSoft, numbers: true)),
                      const SizedBox(width: 10),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.value, required this.onChanged});
  final Board value;
  final ValueChanged<Board> onChanged;

  /// The three boards shown.
  static const boards = [Board.week, Board.stars, Board.medals];

  static IconData _icon(Board b) => switch (b) {
    Board.week => Icons.local_fire_department_rounded,
    Board.stars => Icons.star_rounded,
    Board.classic => Icons.all_inclusive_rounded,
    Board.medals => Icons.military_tech_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: glass(26),
      child: Row(
        children: [
          for (final b in boards)
            Expanded(
              child: Semantics(
                button: true,
                selected: b == value,
                child: GestureDetector(
                  onTap: () => onChanged(b),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: b == value
                          ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Palette.buttonStart, Palette.buttonEnd])
                          : null,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: b == value ? const [BoxShadow(color: Color(0x40FF5C8A), blurRadius: 8, offset: Offset(0, 3))] : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_icon(b), size: 19, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(b.label, style: PopType.of(14, 1000, color: Colors.white)),
                          ],
                        ),
                      ),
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

/// "Top 10 win coins every Monday", with the prizes and days left.
class _PrizeBanner extends StatelessWidget {
  const _PrizeBanner();

  @override
  Widget build(BuildContext context) {
    final days = 7 - (dayNumber(DateTime.now()) + 3) % 7;
    const brown = Color(0xFF7A4A00);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF4CC), Color(0xFFFFE08A)]),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF5B400), width: 2),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFD23F), Color(0xFFFF9A1A)]),
            ),
            child: const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('Top 10 win coins!', style: PopType.of(16, 1000, color: brown)),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFFFF5C8A), borderRadius: BorderRadius.circular(10)),
                      child: Text(days == 1 ? 'Ends tonight' : '$days days left', style: PopType.of(11, 1000, color: Colors.white)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (place, coins) in const [('1st', 500), ('2nd', 300), ('3rd', 200), ('4–10', 100)]) ...[
                        Text(place, style: PopType.of(12, 900, color: brown)),
                        const SizedBox(width: 2),
                        const CoinIcon(size: 14),
                        Text('$coins', style: PopType.of(12, 1000, color: brown, numbers: true)),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Marks one of the Bubblop crew, so nobody takes it for a real player.
class _BotTag extends StatelessWidget {
  const _BotTag();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(left: 5),
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
    decoration: BoxDecoration(color: const Color(0xFF8C93C8), borderRadius: BorderRadius.circular(7)),
    child: Text('BOT', style: PopType.of(9, 1000, color: Colors.white, spacing: 0.5)),
  );
}

/// Says who the bots are, above the board.
class _CrewNote extends StatelessWidget {
  const _CrewNote();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      'Race the Bubblop crew (bots) while more players join!',
      textAlign: TextAlign.center,
      style: PopType.of(13, 900, color: Colors.white),
    ),
  );
}

const _places = [Color(0xFFFFC21A), Color(0xFFB8C4D6), Color(0xFFE09155)];

/// The top three on shiny blocks, first in the middle and tallest, with a
/// trophy and sun rays behind the winner.
class _Podium extends StatelessWidget {
  const _Podium({required this.entries, required this.me, required this.onOpen});
  final List<BoardEntry> entries;
  final String? me;
  final ValueChanged<BoardEntry> onOpen;

  @override
  Widget build(BuildContext context) {
    Widget spot(int i, double block) {
      if (i >= entries.length) return const Expanded(child: SizedBox());
      final e = entries[i];
      final medal = _places[i];
      final first = i == 0;
      final size = first ? 84.0 : 64.0;
      return Expanded(
        child: GestureDetector(
          onTap: () => onOpen(e),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                width: size + 30,
                height: size + (first ? 26 : 0),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: [
                    if (first)
                      Positioned(
                        bottom: -20,
                        child: CustomPaint(size: const Size(150, 150), painter: _GlowPainter()),
                      ),
                    PlayerAvatar(avatar: e.avatar, frame: NameFrame.byName(e.frame), size: size),
                    if (first) const Positioned(top: -6, child: Icon(Icons.emoji_events_rounded, color: Color(0xFFFFC21A), size: 30)),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(e.name, style: PopType.of(14, 1000, color: !e.bot && e.name == me ? const Color(0xFFFFF3B8) : Colors.white)),
                    if (e.bot) const _BotTag(),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 3),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(10)),
                child: Text(_formatted(e.value), style: PopType.of(13, 1000, color: Palette.accent, numbers: true)),
              ),
              const SizedBox(height: 6),
              Container(
                height: block,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color.lerp(medal, Colors.white, 0.45)!, medal, Color.lerp(medal, Colors.black, 0.15)!],
                  ),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${i + 1}',
                  style: PopType.of(first ? 40 : 32, 1000, color: Colors.white).copyWith(
                    shadows: [Shadow(color: Color.lerp(medal, Colors.black, 0.4)!, offset: const Offset(0, 2))],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: SizedBox(
        height: 262,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [spot(1, 66), spot(0, 92), spot(2, 48)]),
      ),
    );
  }
}

/// Soft gold glow and rays behind first place.
class _GlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(colors: [Color(0xAAFFF3B8), Color(0x00FFF3B8)]).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final ray = Paint()..color = const Color(0x2EFFFFFF);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(c.dx + math.cos(a - 0.12) * r, c.dy + math.sin(a - 0.12) * r)
          ..lineTo(c.dx + math.cos(a + 0.12) * r, c.dy + math.sin(a + 0.12) * r)
          ..close(),
        ray,
      );
    }
  }

  @override
  bool shouldRepaint(_GlowPainter old) => false;
}

class _Row extends StatelessWidget {
  const _Row({required this.entry, required this.mine, required this.onOpen});
  final BoardEntry entry;
  final bool mine;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final medals = MedalCode.best(MedalCode.decode(entry.medals), count: 5);
    return GestureDetector(
      onTap: onOpen,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
        decoration: BoxDecoration(
          color: mine ? const Color(0xFFFFF6D6) : Palette.card,
          borderRadius: BorderRadius.circular(22),
          border: mine ? Border.all(color: Palette.gold, width: 2) : null,
          boxShadow: [BoxShadow(color: Palette.panelShadow, blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Palette.well, shape: BoxShape.circle),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('${entry.rank}', style: PopType.of(15, 1000, color: Palette.inkSoft, numbers: true)),
              ),
            ),
            const SizedBox(width: 6),
            PlayerAvatar(avatar: entry.avatar, frame: NameFrame.byName(entry.frame), size: 50),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(entry.name, style: PopType.of(16, 1000)))),
                      if (entry.bot) const _BotTag(),
                    ],
                  ),
                  if (medals.isNotEmpty) ...[const SizedBox(height: 2), MedalStrip(medals: medals, size: 18)],
                ],
              ),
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
            Board.medals => 'Win a medal to get on this board!',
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
                if (note.isNotEmpty) Text(note, maxLines: 2, style: PopType.of(12, 800, color: Palette.inkSoft)),
              ],
            ),
          ),
          if (rank != null) Text(_formatted(me.value), style: PopType.of(16, 1000, color: Palette.accent, numbers: true)),
        ],
      ),
    );
  }
}

/// A player's card: big character, name, place, a few numbers and all their
/// medals. Report is tucked at the bottom.
class _PlayerCard extends StatelessWidget {
  const _PlayerCard({required this.entry, required this.board, this.onReport});
  final BoardEntry entry;
  final Board board;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final medals = MedalCode.decode(entry.medals);
    final points = MedalCode.points(medals);
    Widget stat(IconData icon, String value, String label, Color color) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: PopType.of(17, 1000, numbers: true)),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: PopType.of(11, 800, color: Palette.inkSoft)),
            ),
          ],
        ),
      ),
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 62),
                padding: const EdgeInsets.fromLTRB(16, 72, 16, 8),
                decoration: BoxDecoration(
                  color: Palette.card,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(entry.name, textAlign: TextAlign.center, style: PopType.of(24, 1000)),
                    if (entry.bot)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text('Bubblop crew · a bot, not a real player', style: PopType.of(12, 900, color: Palette.inkSoft)),
                      ),
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                      decoration: BoxDecoration(
                        color: entry.rank >= 1 && entry.rank <= 3 ? _places[entry.rank - 1] : Palette.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('#${entry.rank} · ${board.label}', style: PopType.of(13, 1000, color: Colors.white)),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        stat(Icons.terrain_rounded, _formatted(entry.levels), 'levels', Palette.accent),
                        stat(Icons.star_rounded, _formatted(entry.stars), 'stars', Palette.gold),
                        stat(Icons.all_inclusive_rounded, _formatted(entry.best), 'Classic', Palette.buttonEnd),
                        stat(Icons.military_tech_rounded, '$points', 'medal pts', const Color(0xFF3FA9F5)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Palette.well, borderRadius: BorderRadius.circular(18)),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final k in MedalKind.values)
                            Tooltip(
                              message: '${k.title}: ${medals[k]!.label}',
                              child: MedalBadge(kind: k, tier: medals[k]!, size: 40),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (onReport != null)
                          TextButton.icon(
                            onPressed: onReport,
                            icon: Icon(Icons.flag_rounded, size: 16, color: Palette.inkSoft),
                            label: Text('Report name', style: PopType.of(12, 900, color: Palette.inkSoft)),
                          ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Close', style: PopType.of(15, 1000, color: Palette.accent)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PlayerAvatar(avatar: entry.avatar, frame: NameFrame.byName(entry.frame), size: 128),
            ],
          ),
        ),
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
                NameForm(online: online, progress: progress, button: 'Save', onDone: () => Navigator.pop(context), onTap: onTap),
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
