import 'package:pop_core/pop_core.dart';
import 'package:test/test.dart';

void main() {
  group('Power-ups', () {
    test('rainbow pop clears every ball of the current colour without using a drop', () {
      final game = Game(seed: 3, board: Board.parse('''
        R.....
        RG.B..
        GRBGR.
      '''), scriptedQueue: const [0, 1, 2]);
      expect(game.currentColor, 0);
      final moves = game.moves;
      final result = game.rainbowPop();
      expect(result.accepted, isTrue);
      expect(game.moves, moves, reason: 'not a drop');
      expect(game.board.toPicture().contains('R'), isFalse);
      expect(game.currentColor, 0, reason: 'the queue stays');
      final first = result.events.whereType<ChainStep>().first;
      expect(first.orbsPopped, 4);
      expect(result.points, greaterThan(0));
    });

    test('rainbow pop is refused when no ball has the colour', () {
      final game = Game(seed: 3, board: Board.parse('''
        GB....
      '''), scriptedQueue: const [0]);
      expect(game.rainbowPop().accepted, isFalse);
    });

    test('freeze holds the rising rows back for that many drops', () {
      final game = Game(seed: 5);
      final before = game.pressure;
      expect(game.freezeRows(5), isTrue);
      expect(game.pressure, before + 5);
      final still = Game(seed: 5, config: const RulesConfig(rowsRise: false));
      expect(still.freezeRows(5), isFalse, reason: 'nothing rises on a puzzle level');
    });

    test('extra drops only for a level with a drop limit', () {
      final limited = Game(seed: 5, dropLimit: 10);
      expect(limited.addDrops(5), isTrue);
      expect(limited.dropsLeft, 15);
      expect(Game(seed: 5).addDrops(5), isFalse);
    });

    test('a round out of drops can carry on with more (a rewarded video)', () {
      final game = Game(seed: 5, config: const RulesConfig(rowsRise: false), dropLimit: 2);
      expect(game.canRevive, isFalse, reason: 'still playing');
      game.drop(0);
      game.drop(1);
      expect(game.isOver, isTrue);
      expect(game.canRevive, isTrue);
      expect(game.revive(5), isTrue);
      expect(game.isOver, isFalse);
      expect(game.dropsLeft, 5);
      expect(game.drop(2).accepted, isTrue);
      expect(Game(seed: 5).revive(5), isFalse, reason: 'Endless has no drop limit');
    });

    test('lightning pops the balls in the bottom row', () {
      final game = Game(seed: 3, board: Board.parse('''
        G.....
        RBr#GY
      '''), scriptedQueue: const [0, 1, 2]);
      final result = game.lightning();
      expect(result.accepted, isTrue);
      final first = result.events.whereType<ChainStep>().first;
      expect(first.orbsPopped, 4, reason: 'R, B, G, Y; the shell and stone stay');
      expect(game.moves, 0);
    });

    test('a points multiplier doubles what a move scores', () {
      Game make() => Game(seed: 3, board: Board.parse('''
        RRR...
      '''), scriptedQueue: const [0, 1, 2]);
      final normal = make()..drop(3);
      final doubled = make()..pointsMultiplier = 2;
      doubled.drop(3);
      expect(normal.score, greaterThan(0));
      expect(doubled.score, normal.score * 2);
    });

    test('swap puts the next ball first', () {
      final game = Game(seed: 3, scriptedQueue: const [0, 1, 2]);
      expect(game.queue.take(2), [0, 1]);
      expect(game.swapNext(), isTrue);
      expect(game.queue.take(2), [1, 0]);
      expect(game.moves, 0);
      final same = Game(seed: 3, scriptedQueue: const [2, 2, 1]);
      expect(same.swapNext(), isFalse);
    });
  });
}
