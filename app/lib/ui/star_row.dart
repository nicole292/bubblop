import 'package:flutter/material.dart';

import '../game/palette.dart';

/// Three stars for a won level that pop in one by one: gold for the ones
/// earned, pale for the rest.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 44});
  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 1 ? 0 : size * 0.2),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 500 + i * 250),
              curve: Interval(i / 3 * 0.6, 1, curve: Curves.elasticOut),
              builder: (context, t, child) => Transform.scale(scale: t, child: child),
              child: Icon(
                Icons.star_rounded,
                size: i == 1 ? size * 1.2 : size,
                color: i < stars ? Palette.gold : Palette.pipEmpty,
                shadows: i < stars ? [Shadow(color: Palette.gold.withValues(alpha: 0.5), blurRadius: 10)] : null,
              ),
            ),
          ),
      ],
    );
  }
}
