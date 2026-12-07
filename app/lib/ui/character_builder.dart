import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/palette.dart';
import '../online/online.dart';
import '../progress/progress.dart';
import 'avatar.dart';
import 'avatar_maker.dart';
import 'buttons.dart';
import 'characters.dart';
import 'glass.dart';
import 'type.dart';

/// The parts of a character, one tab each.
enum _Tab {
  skin('Colour', Icons.palette_rounded),
  head('Shape', Icons.egg_rounded),
  hair('Hair', Icons.content_cut_rounded),
  hairColor('Hair colour', Icons.brush_rounded),
  eyes('Eyes', Icons.visibility_rounded),
  brows('Brows', Icons.face_rounded),
  mouth('Mouth', Icons.sentiment_very_satisfied_rounded),
  nose('Nose', Icons.water_drop_rounded),
  ears('Ears', Icons.hearing_rounded),
  cheeks('Cheeks', Icons.favorite_rounded),
  hat('Hat', Icons.school_rounded),
  extra('Extras', Icons.auto_awesome_rounded),
  backdrop('Back', Icons.wallpaper_rounded);

  const _Tab(this.label, this.icon);
  final String label;
  final IconData icon;

  List<LookPart> get options => switch (this) {
        skin => Skin.values,
        head => HeadShape.values,
        hair => Hair.values,
        hairColor => HairColor.values,
        eyes => EyeStyle.values,
        brows => Brows.values,
        mouth => Mouth.values,
        nose => Nose.values,
        ears => Ears.values,
        cheeks => Cheeks.values,
        hat => Hat.values,
        extra => Extra.values.where((e) => e != Extra.freckles).toList(),
        backdrop => Backdrop.values,
      };
}

/// Build a character from scratch: face colour, shape, hair, eyes, brows,
/// mouth, nose, ears, cheeks, hat, extras and backdrop. Basic parts are
/// free; the fancy ones cost coins, bought once with a tap (and an "Unlock"
/// card). Each tile shows your character wearing that part.
class CharacterBuilder extends StatefulWidget {
  const CharacterBuilder({
    super.key,
    required this.look,
    required this.progress,
    required this.onChanged,
    required this.onTap,
    this.columns = 5,
  });

  final AvatarLook look;
  final Progress progress;
  final ValueChanged<AvatarLook> onChanged;
  final VoidCallback onTap;

  /// Tiles per row.
  final int columns;

  @override
  State<CharacterBuilder> createState() => _CharacterBuilderState();
}

class _CharacterBuilderState extends State<CharacterBuilder> {
  _Tab _tab = _Tab.skin;
  final _random = math.Random();

  bool _owns(LookPart p) => p.price == 0 || widget.progress.ownsItem(lookPartId(p));

  List<(AvatarLook, LookPart, String)> _options() {
    var l = widget.look;
    // Hair colours on a bald head would all look the same.
    if (_tab == _Tab.hairColor && l.hair == Hair.none) l = l.withPart(Hair.short);
    return [for (final p in _tab.options) (l.withPart(p), p, p.label)];
  }

  void _surprise() {
    widget.onTap();
    widget.onChanged(AvatarLook.random(_random, canUse: (p) => _owns(p) && p != Extra.freckles));
  }

  Future<void> _pick(AvatarLook look, LookPart part) async {
    if (_owns(part)) {
      widget.onTap();
      widget.onChanged(look);
      return;
    }
    final progress = widget.progress;
    if (progress.coins < part.price) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('${part.label} costs ${part.price} coins. Win levels to earn them!',
              style: PopType.of(15, 800, color: Colors.white)),
          backgroundColor: Palette.ink,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ));
      return;
    }
    widget.onTap();
    final yes = await showDialog<bool>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.4),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          width: 300,
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          decoration: BoxDecoration(
            color: Palette.card,
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('UNLOCK', style: PopType.panelTitle),
              const SizedBox(height: 10),
              AvatarFace(look: look, size: 130, expression: Expression.wow),
              const SizedBox(height: 10),
              Text(part.label, style: PopType.of(26, 1000, color: Palette.accent)),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CoinIcon(size: 24),
                  const SizedBox(width: 6),
                  Text('${part.price}', style: PopType.of(20, 1000, numbers: true)),
                ],
              ),
              const SizedBox(height: 16),
              BigButton(label: 'Unlock', icon: Icons.lock_open_rounded, onPressed: () => Navigator.pop(context, true)),
              const SizedBox(height: 10),
              SoftButton(label: 'Not now', onPressed: () => Navigator.pop(context, false)),
            ],
          ),
        ),
      ),
    );
    if (yes == true && progress.buyItem(lookPartId(part), part.price)) widget.onChanged(look);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.progress,
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The parts, as round icon chips in a row you can swipe, and a
          // dice for a surprise character.
          SizedBox(
            height: 60,
            child: Row(
              children: [
                Expanded(
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final t in _Tab.values)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.onTap();
                            setState(() => _tab = t);
                          },
                          child: SizedBox(
                            width: 58,
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: t == _tab
                                        ? const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [Palette.buttonStart, Palette.buttonEnd],
                                          )
                                        : null,
                                    color: t == _tab ? null : Palette.well,
                                  ),
                                  child: Icon(t.icon, size: 20, color: t == _tab ? Colors.white : Palette.inkSoft),
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(t.label,
                                      style: PopType.of(11, 900, color: t == _tab ? Palette.accent : Palette.inkSoft)),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Tooltip(
                  message: 'Surprise me!',
                  child: GestureDetector(
                    onTap: _surprise,
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF9B7BFF), Color(0xFF7B5CFF)]),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [BoxShadow(color: Color(0x557B5CFF), blurRadius: 8, offset: Offset(0, 3))],
                      ),
                      child: const Icon(Icons.casino_rounded, color: Colors.white, size: 26),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              final perRow = widget.columns;
              const gap = 6.0;
              final tile = (box.maxWidth - gap * (perRow - 1)) / perRow;
              return Wrap(
                spacing: gap,
                runSpacing: 8,
                children: [
                  for (final (look, part, label) in _options())
                    _Tile(
                      look: look,
                      label: label,
                      size: tile,
                      price: _owns(part) ? 0 : part.price,
                      selected: look == widget.look,
                      onTap: () => _pick(look, part),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.look,
    required this.label,
    required this.size,
    required this.price,
    required this.selected,
    required this.onTap,
  });
  final AvatarLook look;
  final String label;
  final double size;

  /// Coins still needed to use it (0: owned or free).
  final int price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locked = price > 0;
    return Semantics(
      button: true,
      selected: selected,
      label: locked ? '$label, $price coins' : label,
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
                    AvatarFace(look: look, size: size - 11),
                    if (locked)
                      Positioned(
                        right: -4,
                        bottom: -2,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(3, 1, 5, 1),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 3)],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CoinIcon(size: math.max(10, size * 0.16)),
                              const SizedBox(width: 1),
                              Text('$price', style: PopType.of(math.max(9, size * 0.15), 1000, numbers: true)),
                            ],
                          ),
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
                  child: Text(label, style: PopType.of(11, 900, color: selected ? Palette.accent : Palette.inkSoft)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The character builder in a card of its own: a big preview (in your
/// frame) that bounces when you change something, the builder, and Save.
Future<void> showCharacterEditor(
  BuildContext context, {
  required Online online,
  required Progress progress,
  required VoidCallback onTap,
}) =>
    showDialog<void>(
      context: context,
      barrierColor: Palette.scrim.withValues(alpha: 0.45),
      builder: (context) => _Editor(online: online, progress: progress, onTap: onTap),
    );

class _Editor extends StatefulWidget {
  const _Editor({required this.online, required this.progress, required this.onTap});
  final Online online;
  final Progress progress;
  final VoidCallback onTap;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late AvatarLook _look = AvatarLook.parse(widget.online.avatar);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          decoration: BoxDecoration(
            color: Palette.card,
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [BoxShadow(color: Color(0x663A2D9E), blurRadius: 30, offset: Offset(0, 12))],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 48),
                    Expanded(child: Text('MY CHARACTER', textAlign: TextAlign.center, style: PopType.panelTitle)),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: Palette.inkSoft),
                    ),
                  ],
                ),
                TweenAnimationBuilder<double>(
                  key: ValueKey(_look),
                  tween: Tween(begin: 0.8, end: 1),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.elasticOut,
                  builder: (context, k, child) => Transform.scale(scale: k, child: child),
                  child: PlayerAvatar(avatar: _look.encode(), frame: widget.progress.frame, size: 150),
                ),
                const SizedBox(height: 10),
                CharacterBuilder(
                  look: _look,
                  progress: widget.progress,
                  onTap: widget.onTap,
                  onChanged: (look) => setState(() => _look = look),
                ),
                const SizedBox(height: 14),
                BigButton(
                  label: 'Save',
                  icon: Icons.check_rounded,
                  onPressed: () {
                    widget.online.setAvatar(_look.encode());
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
