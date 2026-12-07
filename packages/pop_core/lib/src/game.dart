import 'dart:math' as math;

import 'board.dart';
import 'cell.dart';
import 'color_bag.dart';
import 'events.dart';
import 'random.dart';
import 'resolver.dart';
import 'rules_config.dart';
import 'scoring.dart';

/// The outcome of one [Game.drop] call.
class MoveResult {
  const MoveResult.rejected()
      : accepted = false,
        events = const [],
        points = 0;

  const MoveResult(this.events, this.points) : accepted = true;

  /// False when the drop was illegal (full column, game over, bad index).
  /// A rejected drop changes nothing.
  final bool accepted;
  final List<GameEvent> events;
  final int points;
}

/// One round of Project POP. All gameplay state lives here; the app reads it
/// and animates the events returned by [drop]. To restart, create a new Game.
class Game {
  Game({
    required this.seed,
    this.config = const RulesConfig(),
    Board? board,
    List<int> scriptedQueue = const [],
    int? dropLimit,
    String? layout,
  })  : _board = board?.copy() ?? Board(config.columns, config.rows),
        _bag = ColorBag(SeededRandom(seed)),
        // Rising rows use their own generator so they never shift which
        // colours the player is dealt.
        _rowRandom = SeededRandom(seed ^ 0x5BD1E995),
        _script = List.of(scriptedQueue),
        // ignore: prefer_initializing_formals
        _dropLimit = dropLimit {
    if (_board.columns != config.columns || _board.rows != config.rows) {
      throw ArgumentError('Board size does not match RulesConfig');
    }
    _pressure = config.pressureInterval(_level);
    while (_queue.length < config.previewLength) {
      _queue.add(_nextColor());
    }
    _nextRow = _generateRow();
    // A fresh round (no board given) starts with some rows already risen,
    // or with a level's hand-built [layout].
    if (board == null && layout != null) {
      _placeLayout(layout);
    } else if (board == null) {
      for (var i = 0; i < config.startRows; i++) {
        _raiseRow();
      }
      _placeOpenRows();
    }
  }

  /// Builds the starting board from a level layout, top line first like
  /// [Board.parse]: `o` a ball and `s` a shell of a dealt colour, `#` a
  /// stone, `*` a bomb, `.` empty, or a fixed cell in [Board.parse]
  /// letters. Balls are re-dealt until no group is already complete.
  void _placeLayout(String layout) {
    final lines = layout
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final colorCount = config.colorsForLevel(_level);
    for (var i = lines.length - 1; i >= 0; i--) {
      final row = lines.length - 1 - i;
      for (var col = 0; col < config.columns; col++) {
        final ch = lines[i][col];
        switch (ch) {
          case '.':
            break;
          case 'o':
            for (var attempt = 0; attempt < 12; attempt++) {
              _board.set(col, row, Cell.orb(_rowRandom.nextInt(colorCount)));
              if (findGroups(_board, config.matchSize).isEmpty) break;
            }
          case 's':
            _board.set(col, row, Cell.shell(_rowRandom.nextInt(colorCount)));
          default:
            _board.set(col, row, Board.parse(ch, columns: 1, rows: 1).at(0, 0));
        }
      }
    }
  }

  /// Lays [RulesConfig.startOpenRows] rows of ordinary balls on top, retrying
  /// colours until no group is already complete.
  void _placeOpenRows() {
    final colorCount = config.colorsForLevel(_level);
    for (var r = 0; r < config.startOpenRows; r++) {
      for (var col = 0; col < config.columns; col++) {
        final row = _board.height(col);
        if (row >= config.rows) continue;
        for (var attempt = 0; attempt < 12; attempt++) {
          _board.set(col, row, Cell.orb(_rowRandom.nextInt(colorCount)));
          if (findGroups(_board, config.matchSize).isEmpty) break;
        }
        if (findGroups(_board, config.matchSize).isNotEmpty) _board.set(col, row, null);
      }
    }
  }

  final int seed;
  final RulesConfig config;

  /// A level's number of drops; the round ends when they are used up.
  /// Null: no limit (Endless). Grows with [addDrops].
  int? get dropLimit => _dropLimit;
  int? _dropLimit;

  final Board _board;
  final ColorBag _bag;
  final SeededRandom _rowRandom;
  final List<int> _script;
  final List<int> _queue = [];

  int _score = 0;

  /// Points of every move are multiplied by this (2 during Fever in the
  /// app). Always 1 in the levels' recorded winning lines.
  int pointsMultiplier = 1;
  int _level = 1;
  int _orbsCleared = 0;
  int _moves = 0;
  late int _pressure;
  late List<Cell> _nextRow;
  bool _isOver = false;

  /// A copy of the board; changing it does not affect the game.
  Board get board => _board.copy();
  int get score => _score;
  int get level => _level;
  int get orbsCleared => _orbsCleared;
  int get moves => _moves;

  /// Drops left before [dropLimit] ends the round, or null without a limit.
  int? get dropsLeft => dropLimit == null ? null : math.max(0, dropLimit! - _moves);

  /// Drops remaining until the next row rises.
  int get pressure => _pressure;

  /// The row that will rise next, left to right. Shown to the player so
  /// they can plan around its colours.
  List<Cell> get nextRow => List.unmodifiable(_nextRow);
  bool get isOver => _isOver;

  /// The current orb first, then the upcoming ones.
  List<int> get queue => List.unmodifiable(_queue);
  int get currentColor => _queue.first;

  bool canDrop(int column) =>
      !_isOver &&
      column >= 0 &&
      column < config.columns &&
      !_board.isColumnFull(column);

  /// The row the current orb would land in, or null if [column] is not legal.
  int? landingRow(int column) => canDrop(column) ? _board.height(column) : null;

  /// Whether one of the player's bombs can go into [column]. Unlike a ball,
  /// a bomb also fits a full column: it goes off on the top cell.
  bool canBomb(int column) =>
      !_isOver && column >= 0 && column < config.columns;

  MoveResult drop(int column) {
    if (!canDrop(column)) return const MoveResult.rejected();

    final events = <GameEvent>[];
    _moves++;

    final color = _queue.removeAt(0);
    _queue.add(_nextColor());
    final row = _board.height(column);
    _board.set(column, row, Cell.orb(color));
    events.add(OrbDropped(column: column, row: row, color: color));

    return _settle(events, resolveChains(_board, config));
  }

  /// Drops one of the player's bombs into [column]. It goes off where it
  /// lands, clearing the 3×3 square around it (bombs in range go off too),
  /// then everything falls and chains as usual. Uses a drop like a ball, but
  /// leaves the ball queue alone.
  MoveResult dropBomb(int column) {
    if (!canBomb(column)) return const MoveResult.rejected();

    final events = <GameEvent>[];
    _moves++;
    final row = math.min(_board.height(column), config.rows - 1);
    events.add(BombDropped(column: column, row: row));
    final blasts = detonate(_board, [(col: column, row: row)]);
    final falls = applyGravity(_board);
    final steps = [
      ChainStep(
        step: 1,
        groups: const [],
        cracked: const {},
        falls: falls,
        points: chainStepPoints(
            groupSizes: const [],
            distinctColors: 0,
            cracked: 0,
            step: 1,
            blasted: blastedCount(blasts)),
        blasts: blasts,
      ),
      ...resolveChains(_board, config, firstStep: 2),
    ];
    return _settle(events, steps);
  }

  /// Scores [steps], then levels, rising rows and the end of the round, as
  /// after every drop.
  MoveResult _settle(List<GameEvent> events, List<ChainStep> steps) {
    var points = 0;
    for (final step in steps) {
      points += step.points;
      _orbsCleared += step.orbsPopped + step.orbsBlasted;
      events.add(step);
    }

    if (steps.isNotEmpty && _board.isEmpty) {
      final bonus = boardClearBonus(_level);
      points += bonus;
      events.add(BoardCleared(bonus));
    }

    final newLevel = 1 + _orbsCleared ~/ config.orbsPerLevel;
    if (newLevel > _level) {
      _level = newLevel;
      events.add(LevelUp(_level));
    }

    final interval = config.pressureInterval(_level);
    if (steps.length >= 2 && config.chainRelief > 0) {
      _pressure = math.min(_pressure + config.chainRelief, interval);
    }
    // Rows that stay still never count down.
    if (config.rowsRise) _pressure--;
    if (!config.rowsRise) {
      // Nothing rises.
    } else if (_pressure <= 0 && steps.isNotEmpty && _anyColumnFull()) {
      // The row would push a full column off the top, but this drop popped:
      // it waits one more drop, a last chance to make room.
      _pressure = 1;
    } else if (_pressure <= 0) {
      _pressure = config.pressureInterval(_level);
      if (_anyColumnFull()) {
        _isOver = true;
        events.add(const GameOver(GameOverReason.overflow));
      } else {
        events.add(RowRose(_raiseRow()));
      }
    }

    if (!_isOver && _board.isFull) {
      _isOver = true;
      events.add(const GameOver(GameOverReason.boardFull));
    }

    if (!_isOver && dropsLeft == 0) {
      _isOver = true;
      events.add(const GameOver(GameOverReason.outOfDrops));
    }

    points *= pointsMultiplier;
    _score += points;
    return MoveResult(events, points);
  }

  // --- Undo ------------------------------------------------------------------

  /// Everything about the round right now, to go back to with [restore]
  /// (the undo button). Taking one changes nothing.
  GameSnapshot snapshot() => GameSnapshot._(
        board: _board.copy(),
        bag: _bag.state,
        rowRandom: _rowRandom.state,
        script: List.of(_script),
        queue: List.of(_queue),
        score: _score,
        level: _level,
        orbsCleared: _orbsCleared,
        moves: _moves,
        pressure: _pressure,
        nextRow: List.of(_nextRow),
        isOver: _isOver,
        dropLimit: _dropLimit,
        rowsMade: _rowsMade,
      );

  /// Puts the round back exactly as it was when [s] was taken: the same
  /// board, score and drops, and the same balls and rows to come.
  void restore(GameSnapshot s) {
    for (var row = 0; row < config.rows; row++) {
      for (var col = 0; col < config.columns; col++) {
        _board.set(col, row, s.board.at(col, row));
      }
    }
    _bag.state = s.bag;
    _rowRandom.state = s.rowRandom;
    _script
      ..clear()
      ..addAll(s.script);
    _queue
      ..clear()
      ..addAll(s.queue);
    _score = s.score;
    _level = s.level;
    _orbsCleared = s.orbsCleared;
    _moves = s.moves;
    _pressure = s.pressure;
    _nextRow = List.of(s.nextRow);
    _isOver = s.isOver;
    _dropLimit = s.dropLimit;
    _rowsMade = s.rowsMade;
  }

  // --- Power-ups (bought with coins). None of them uses a drop. ---------

  /// Pops every ball of the current ball's colour at once, then everything
  /// falls and chains as usual. The ball queue stays as it is. Rejected when
  /// the round is over or no ball has that colour.
  MoveResult rainbowPop() {
    if (_isOver) return const MoveResult.rejected();
    final color = currentColor;
    final cells = <CellPos>[];
    for (var col = 0; col < config.columns; col++) {
      for (var row = 0; row < config.rows; row++) {
        final cell = _board.at(col, row);
        if (cell != null && cell.isOrb && cell.color == color) cells.add((col: col, row: row));
      }
    }
    if (cells.isEmpty) return const MoveResult.rejected();
    return _popAndSettle([PoppedGroup(color: color, cells: cells)]);
  }

  /// A lightning ball: pops every ball in the bottom row (shells, stones and
  /// bombs stay), then everything falls and chains as usual. Doesn't use a
  /// drop. Rejected when the round is over or the bottom row has no balls.
  MoveResult lightning() {
    if (_isOver) return const MoveResult.rejected();
    final byColor = <int, List<CellPos>>{};
    for (var col = 0; col < config.columns; col++) {
      final cell = _board.at(col, 0);
      if (cell != null && cell.isOrb) (byColor[cell.color] ??= []).add((col: col, row: 0));
    }
    if (byColor.isEmpty) return const MoveResult.rejected();
    return _popAndSettle([for (final e in byColor.entries) PoppedGroup(color: e.key, cells: e.value)]);
  }

  /// Removes [groups] as the first step of a chain, then lets everything fall
  /// and chain. Scores like a move but doesn't use a drop or raise a row.
  MoveResult _popAndSettle(List<PoppedGroup> groups) {
    for (final g in groups) {
      for (final p in g.cells) {
        _board.set(p.col, p.row, null);
      }
    }
    final falls = applyGravity(_board);
    final steps = [
      ChainStep(
        step: 1,
        groups: groups,
        cracked: const {},
        falls: falls,
        points: chainStepPoints(
            groupSizes: [for (final g in groups) g.cells.length],
            distinctColors: groups.map((g) => g.color).toSet().length,
            cracked: 0,
            step: 1,
            blasted: 0),
      ),
      ...resolveChains(_board, config, firstStep: 2),
    ];
    final events = <GameEvent>[];
    var points = 0;
    for (final step in steps) {
      points += step.points;
      _orbsCleared += step.orbsPopped + step.orbsBlasted;
      events.add(step);
    }
    if (_board.isEmpty) {
      final bonus = boardClearBonus(_level);
      points += bonus;
      events.add(BoardCleared(bonus));
    }
    final newLevel = 1 + _orbsCleared ~/ config.orbsPerLevel;
    if (newLevel > _level) {
      _level = newLevel;
      events.add(LevelUp(_level));
    }
    points *= pointsMultiplier;
    _score += points;
    return MoveResult(events, points);
  }

  /// Swaps the current ball with the one after it (a power-up). Doesn't use
  /// a drop. Refused when the round is over or both are the same colour.
  bool swapNext() {
    if (_isOver || _queue.length < 2 || _queue[0] == _queue[1]) return false;
    final first = _queue[0];
    _queue[0] = _queue[1];
    _queue[1] = first;
    return true;
  }

  /// Holds back the rising rows for [drops] more drops.
  bool freezeRows(int drops) {
    if (_isOver || !config.rowsRise || drops <= 0) return false;
    _pressure += drops;
    return true;
  }

  /// Gives a level with a drop limit [drops] more drops.
  bool addDrops(int drops) {
    if (_isOver || _dropLimit == null || drops <= 0) return false;
    _dropLimit = _dropLimit! + drops;
    return true;
  }

  /// Whether a round that ended by running out of drops (with room left on
  /// the board) can carry on with more drops.
  bool get canRevive => _isOver && _dropLimit != null && dropsLeft == 0 && !_board.isFull;

  /// Carries on a round that ran out of drops, with [drops] more.
  bool revive(int drops) {
    if (!canRevive || drops <= 0) return false;
    _dropLimit = _dropLimit! + drops;
    _isOver = false;
    return true;
  }

  int _nextColor() => _script.isNotEmpty
      ? _script.removeAt(0)
      : _bag.next(config.colorsForLevel(_level));

  bool _anyColumnFull() {
    for (var c = 0; c < config.columns; c++) {
      if (_board.isColumnFull(c)) return true;
    }
    return false;
  }

  /// Rows are generated one rise ahead so [nextRow] can be shown. A level-up
  /// therefore affects the row after the one already previewed. Every
  /// [RulesConfig.bombEvery]th row carries one bomb.
  List<Cell> _generateRow() {
    final colorCount = config.colorsForLevel(_level);
    final row = [
      for (var c = 0; c < config.columns; c++)
        config.risingRowKind == RisingRowKind.shells
            ? Cell.shell(_rowRandom.nextInt(colorCount))
            : const Cell.stone(),
    ];
    _rowsMade++;
    // Only draws from the generator when bombs are on, so other rounds deal
    // exactly the same rows as before.
    if (config.bombEvery > 0 && _rowsMade % config.bombEvery == 0) {
      row[_rowRandom.nextInt(config.columns)] = const Cell.bomb();
    }
    return row;
  }

  int _rowsMade = 0;

  List<Cell> _raiseRow() {
    final newRow = _nextRow;
    _nextRow = _generateRow();
    for (var c = 0; c < config.columns; c++) {
      for (var r = config.rows - 1; r > 0; r--) {
        _board.set(c, r, _board.at(c, r - 1));
      }
      _board.set(c, 0, newRow[c]);
    }
    return newRow;
  }
}

/// A saved moment of a [Game], for undo ([Game.snapshot], [Game.restore]).
class GameSnapshot {
  GameSnapshot._({
    required this.board,
    required this.bag,
    required this.rowRandom,
    required this.script,
    required this.queue,
    required this.score,
    required this.level,
    required this.orbsCleared,
    required this.moves,
    required this.pressure,
    required this.nextRow,
    required this.isOver,
    required this.dropLimit,
    required this.rowsMade,
  });

  final Board board;
  final (List<int>, int) bag;
  final int rowRandom;
  final List<int> script;
  final List<int> queue;
  final int score;
  final int level;
  final int orbsCleared;
  final int moves;
  final int pressure;
  final List<Cell> nextRow;
  final bool isOver;
  final int? dropLimit;
  final int rowsMade;
}
