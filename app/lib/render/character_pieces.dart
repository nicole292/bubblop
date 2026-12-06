import 'dart:ui';

import '../progress/cosmetics.dart';
import '../ui/characters.dart';

/// The character a character piece is dressed as, or null for other pieces.
Character? pieceCharacter(PieceShape shape) => switch (shape) {
      PieceShape.puppy => Character.dog,
      PieceShape.chick => Character.chick,
      PieceShape.panda => Character.panda,
      PieceShape.piggy => Character.pig,
      PieceShape.fox => Character.fox,
      PieceShape.penguin => Character.penguin,
      PieceShape.koala => Character.koala,
      PieceShape.owl => Character.owl,
      PieceShape.ghost => Character.ghost,
      PieceShape.alien => Character.alien,
      PieceShape.robot => Character.robot,
      PieceShape.dino => Character.dino,
      PieceShape.dragon => Character.dragon,
      PieceShape.unicorn => Character.unicorn,
      _ => null,
    };

/// How big the ball of a character piece is, in ball radii: a little
/// smaller, so ears and horns fit in the cell.
const characterHead = 0.9;

/// Draws a character piece of radius [r] centred on [c] in [color]: its
/// ears behind, then [ball] (the shaded ball, drawn by the caller at
/// [characterHead] × [r]), then its face in front.
void paintCharacterPiece(Canvas canvas, Offset c, double r, Character ch, Color color, void Function() ball) {
  final look = Look(ch);
  final head = r * characterHead;
  CharacterArt.behind(canvas, c, head, look, body: color, compact: true);
  ball();
  CharacterArt.front(canvas, c, head, look, body: color, hat: false, compact: true);
}
