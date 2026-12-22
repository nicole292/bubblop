import 'package:flutter/material.dart';

import 'avatar_maker.dart';
import 'characters.dart';

/// A player's picture: their built character ([AvatarLook], saved as text) in
/// its round backdrop, with a thin white ring.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, required this.avatar, required this.size, this.expression = Expression.happy});

  /// A saved [AvatarLook] ("@0a3…"; old saves like "fox" still work).
  final String avatar;
  final double size;
  final Expression expression;

  @override
  Widget build(BuildContext context) {
    final inner = size * 0.88;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: inner,
            height: inner,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 4, offset: const Offset(0, 2))],
            ),
            child: AvatarFace(look: AvatarLook.parse(avatar), size: inner, expression: expression),
          ),
          IgnorePointer(
            child: Container(
              width: inner + size * 0.04,
              height: inner + size * 0.04,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: size * 0.04)),
            ),
          ),
        ],
      ),
    );
  }
}

/// A result card with the player's character peeking over its top edge,
/// bobbing gently: happy on a win, sad on a loss, amazed at a new best.
class BuddyCard extends StatefulWidget {
  const BuddyCard({
    super.key,
    required this.avatar,
    required this.expression,
    required this.child,
    this.size = 92,
  });

  final String avatar;
  final Expression expression;
  final double size;

  /// The card itself (with its own decoration).
  final Widget child;

  @override
  State<BuddyCard> createState() => _BuddyCardState();
}

class _BuddyCardState extends State<BuddyCard> with SingleTickerProviderStateMixin {
  late final _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Padding(padding: EdgeInsets.only(top: s * 0.62), child: widget.child),
        AnimatedBuilder(
          animation: _bob,
          builder: (context, child) {
            final t = Curves.easeInOut.transform(_bob.value);
            // Sad: droops side to side. Otherwise: hops.
            return widget.expression == Expression.sad
                ? Transform.rotate(angle: (t - 0.5) * 0.12, child: child)
                : Transform.translate(offset: Offset(0, -t * 6), child: child);
          },
          child: PlayerAvatar(avatar: widget.avatar, size: s, expression: widget.expression),
        ),
      ],
    );
  }
}
