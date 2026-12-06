import 'package:pop_core/pop_core.dart';
import 'package:test/test.dart';

import 'generated_solutions.dart';
import 'level_solutions.dart';

void main() {
  group('LevelTracker', () {
    test('counts score, popped balls and the longest chain from moves', () {
      // The 3-step chain board from game_test: column 5 sets it off.
      final game = Game(
        seed: 1,
        board: Board.parse('''
          GG....
          YRR...
          RgGR..
          RBBB..
        '''),
        scriptedQueue: const [3],
      );
      final tracker = LevelTracker(const LevelDef(0, 1, [LevelGoal.chain(3)]));
      final result = game.drop(4);
      tracker.record(result);

      final steps = result.events.whereType<ChainStep>().toList();
      expect(tracker.score, result.points);
      expect(tracker.score, game.score);
      expect(tracker.popped, steps.fold(0, (sum, s) => sum + s.orbsPopped));
      expect(tracker.popped, game.orbsCleared);
      expect(tracker.bestChain, steps.length);
    });

    test('the longest chain is kept; a later shorter chain does not lower it', () {
      final tracker = LevelTracker(const LevelDef(0, 1, [LevelGoal.chain(2)]));
      tracker.bestChain = 3;
      tracker.record(const MoveResult([], 0));
      expect(tracker.bestChain, 3);
    });

    test('rejected moves change nothing', () {
      final tracker = LevelTracker(const LevelDef(0, 1, [LevelGoal.pop(4)]));
      tracker.record(const MoveResult.rejected());
      expect((tracker.score, tracker.popped, tracker.bestChain), (0, 0, 0));
    });

    test('a level is complete only when every goal is met', () {
      final tracker = LevelTracker(const LevelDef(0, 1, [LevelGoal.score(100), LevelGoal.chain(2)]));
      expect(tracker.complete, isFalse);
      tracker.score = 150;
      expect(tracker.complete, isFalse, reason: 'chain still missing');
      tracker.bestChain = 2;
      expect(tracker.complete, isTrue);
    });

    test('progress never shows more than the target', () {
      final tracker = LevelTracker(const LevelDef(0, 1, [LevelGoal.pop(10)]))..popped = 37;
      expect(tracker.progress(tracker.level.goals.single), 10);
    });

    test('goal wording', () {
      expect(const LevelGoal.score(600).text, 'Score 600 points');
      expect(const LevelGoal.pop(40).text, 'Pop 40 balls of any colour');
      expect(const LevelGoal.chain(3).text, 'Make a ×3 chain');
      expect(const LevelGoal.crack(12).text, 'Crack 12 shells');
      expect(const LevelGoal.blast(3).text, 'Blast 3 bombs');
    });

    test('cracked shells are counted from the moves', () {
      // Popping the four reds cracks the shell above them and the one beside.
      final game = Game(
        seed: 1,
        board: Board.parse('''
          g.....
          RRR.b.
        '''),
        scriptedQueue: const [0],
      );
      final tracker = LevelTracker(const LevelDef(0, 1, [LevelGoal.crack(2)]));
      final result = game.drop(3);
      tracker.record(result);
      expect(result.events.whereType<ChainStep>(), isNotEmpty);
      expect(tracker.cracked, 2);
      expect(tracker.complete, isTrue);
    });
  });

  group('LevelDef', () {
    test('a drop limit ends the round when the drops are used up', () {
      final game = const LevelDef(0, 7, [LevelGoal.pop(999)], drops: 3).newGame();
      expect(game.dropsLeft, 3);
      game.drop(0);
      game.drop(1);
      expect((game.dropsLeft, game.isOver), (1, false));
      final last = game.drop(2);
      expect(game.dropsLeft, 0);
      expect(game.isOver, isTrue);
      expect(last.events.whereType<GameOver>().single.reason, GameOverReason.outOfDrops);
      expect(game.drop(3).accepted, isFalse);
    });

    test('without a limit there is no drop count', () {
      expect(const LevelDef(0, 7, [LevelGoal.pop(5)]).newGame().dropsLeft, isNull);
    });

    test('setups change the round as described', () {
      final wall = const LevelDef(0, 7, [LevelGoal.crack(5)], setup: LevelSetup.wall).newGame();
      var shells = 0;
      for (var c = 0; c < wall.config.columns; c++) {
        for (var r = 0; r < wall.config.rows; r++) {
          if (wall.board.at(c, r)?.kind == CellKind.shell) shells++;
        }
      }
      expect(shells, 3 * wall.config.columns);

      final calm = const LevelDef(0, 7, [LevelGoal.chain(3)], setup: LevelSetup.calm).newGame();
      expect(calm.config.colorsForLevel(1), 3);
      expect(calm.config.colorsForLevel(99), 3, reason: 'stays at three colours');

      final rush = const LevelDef(0, 7, [LevelGoal.pop(5)], setup: LevelSetup.rush).newGame();
      expect(rush.pressure, lessThan(const RulesConfig().pressureInterval(1)));
      for (final setup in LevelSetup.values.skip(1)) {
        expect(setup.label, isNotEmpty);
        expect(setup.about, isNotEmpty);
      }
    });
  });

  group('Campaign', () {
    test('1500 levels (60 hand-made, 1440 generated), numbered in order, each with one to three goals', () {
      expect(Campaign.count, 1500);
      expect(Campaign.handmade.length, 60);
      for (var i = 0; i < Campaign.count; i++) {
        final level = Campaign.levels[i];
        expect(level.number, i + 1);
        // Only the hard chapters (41-60) ask for three things at once.
        expect(level.goals.length, inInclusiveRange(1, level.number > 40 ? 3 : 2));
        expect(level.goals.every((g) => g.target > 0), isTrue);
      }
      expect(Campaign.level(7).number, 7);
    });

    test('each goal type is introduced alone before levels combine them', () {
      for (final kind in GoalKind.values) {
        final first = Campaign.levels
            .firstWhere((l) => l.goals.any((g) => g.kind == kind));
        expect(first.goals, hasLength(1), reason: '$kind first appears combined');
      }
      expect(Campaign.levels.take(20).every((l) => l.goals.length == 1), isTrue);
    });

    test('blast goals only appear where there are bombs', () {
      for (final level in Campaign.levels) {
        if (level.goals.any((g) => g.kind == GoalKind.blast)) {
          final game = level.newGame();
          final onBoard = game.board.toPicture().contains('*');
          expect(onBoard || game.config.bombEvery > 0, isTrue,
              reason: 'level ${level.number}');
        }
      }
    });

    test('every layout starts settled, with no group already complete', () {
      for (final level in Campaign.levels.where((l) => l.layout != null)) {
        final board = level.newGame().board;
        expect(applyGravity(board.copy()), isEmpty,
            reason: 'level ${level.number}: something floats');
        expect(findGroups(board, 4), isEmpty,
            reason: 'level ${level.number}: a group is already complete');
        expect(board.isEmpty, isFalse);
      }
    });

    test('puzzle levels never raise a row', () {
      final puzzles = Campaign.levels.where((l) => l.still).toList();
      expect(puzzles, isNotEmpty);
      for (final level in puzzles) {
        expect(level.drops, isNotNull,
            reason: 'level ${level.number}: a puzzle needs a drop limit');
        final game = level.newGame();
        for (var i = 0; i < 25 && !game.isOver; i++) {
          final column = [for (var c = 0; c < 6; c++) (i + c) % 6]
              .firstWhere(game.canDrop, orElse: () => -1);
          if (column < 0) break;
          final result = game.drop(column);
          expect(result.events.whereType<RowRose>(), isEmpty,
              reason: 'level ${level.number}');
        }
      }
    });

    test('most levels start from their own board', () {
      final layouts = Campaign.levels.where((l) => l.layout != null).length;
      expect(layouts, greaterThanOrEqualTo(25));
    });

    test('generated levels are always the same: building one twice gives the same level', () {
      for (var n = GeneratedLevels.first; n <= GeneratedLevels.last; n += 37) {
        final a = GeneratedLevels.level(n), b = GeneratedLevels.level(n);
        expect((a.seed, a.layout, a.setup, a.drops, a.still, [for (final g in a.goals) g.text].join(", ")),
            (b.seed, b.layout, b.setup, b.drops, b.still, [for (final g in b.goals) g.text].join(", ")));
      }
    });

    test('every level card tells the truth: twists happen, goals have what they need', () {
      for (final l in Campaign.levels) {
        final game = l.newGame();
        final pic = game.board.toPicture();
        final why = 'level ${l.number}';
        final twist = l.twist;
        if (twist != null && l.layout != null) {
          expect(twist.$2.startsWith('Starts'), isFalse, reason: '$why: the layout replaces the start');
        }
        final kinds = l.goals.map((g) => g.kind).toList();
        expect(kinds.toSet().length, kinds.length, reason: '$why: a goal twice');
        if (kinds.contains(GoalKind.crack)) {
          final shellsRise = game.config.rowsRise && game.config.risingRowKind == RisingRowKind.shells;
          expect(pic.contains(RegExp('[a-z]')) || shellsRise, isTrue, reason: '$why: no shells to crack');
        }
        if (kinds.contains(GoalKind.blast)) {
          expect(pic.contains('*') || (game.config.bombEvery > 0 && game.config.rowsRise), isTrue,
              reason: '$why: no bombs to blast');
        }
      }
    });

    test('every level can be won: a recorded winning line meets its goals', () {
      for (final level in Campaign.levels) {
        final moves = levelSolutions[level.number] ?? generatedSolutions[level.number];
        expect(moves, isNotNull, reason: 'no solution for level ${level.number}');
        final game = level.newGame();
        final tracker = LevelTracker(level);
        for (final (i, column) in moves!.indexed) {
          expect(game.isOver, isFalse, reason: 'level ${level.number}: round over before move ${i + 1}');
          expect(tracker.complete, isFalse, reason: 'level ${level.number}: won before the line ended');
          final result = game.drop(column);
          expect(result.accepted, isTrue, reason: 'level ${level.number}: move ${i + 1} rejected');
          tracker.record(result);
        }
        expect(tracker.complete, isTrue, reason: 'level ${level.number} not won by its line');
      }
    });
  });

  test('every level has star thresholds, and its winning line earns at least 1 star', () {
    for (final level in Campaign.levels) {
      final moves = (levelSolutions[level.number] ?? generatedSolutions[level.number])!.length;
      expect(Campaign.starsFor(level.number, moves), greaterThanOrEqualTo(1));
      expect(Campaign.starsFor(level.number, 1), 3, reason: 'level ${level.number}: a very quick win is 3 stars');
      expect(Campaign.starsFor(level.number, 100000), 1);
    }
  });
}
