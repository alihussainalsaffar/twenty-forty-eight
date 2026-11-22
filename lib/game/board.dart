import 'dart:math';

/// The four ways the player can slide the tiles.
enum Direction { up, down, left, right }

/// One numbered tile on the board.
///
/// Every tile keeps the same [id] while it slides around, so the UI can
/// animate it from its old cell to its new one.
class Tile {
  const Tile({
    required this.id,
    required this.value,
    required this.row,
    required this.col,
    this.isNew = false,
    this.merged = false,
  });

  final int id;
  final int value;
  final int row;
  final int col;

  /// True for the tile that just appeared after a move (it "pops in").
  final bool isNew;

  /// True for a tile that was made by merging two tiles in the last move.
  final bool merged;

  Tile copyWith({int? value, int? row, int? col, bool? isNew, bool? merged}) {
    return Tile(
      id: id,
      value: value ?? this.value,
      row: row ?? this.row,
      col: col ?? this.col,
      isNew: isNew ?? this.isNew,
      merged: merged ?? this.merged,
    );
  }

  @override
  String toString() => 'Tile#$id($value @ $row,$col)';
}

/// What happened in one move.
class MoveResult {
  const MoveResult({required this.moved, required this.gained, required this.merges});

  /// False when nothing could slide that way: no new tile is added then.
  final bool moved;

  /// Points earned: the sum of every merged tile's new value.
  final int gained;

  /// How many merges happened.
  final int merges;
}

/// The game rules, with no Flutter code, so they are easy to test.
class Board {
  Board({this.size = 4, this.baseValue = 2, Random? random})
      : assert(size >= 3),
        _random = random ?? Random();

  /// Cells per side: 4 for the classic 4x4 grid (bonus: 3 to 6).
  final int size;

  /// The smallest tile. New tiles are [baseValue] or twice it
  /// (2 or 4 by default; bonus: 4 or 8, 8 or 16).
  final int baseValue;

  final Random _random;

  /// The tiles on the board.
  List<Tile> tiles = [];

  /// Tiles that were merged away in the last move. They slide into the
  /// tile they merged with and then disappear, so the merge looks smooth.
  List<Tile> ghosts = [];

  int score = 0;
  int _nextId = 0;

  /// The tile that wins the game: 2048 when [baseValue] is 2.
  int get target => baseValue * 1024;

  bool get hasWon => tiles.any((t) => t.value >= target);

  /// Clears the board and places 3 or 4 random tiles.
  void start() {
    tiles = [];
    ghosts = [];
    score = 0;
    final count = 3 + _random.nextInt(2);
    for (var i = 0; i < count; i++) {
      addRandomTile(isNew: false);
    }
  }

  /// Puts [baseValue] (90%) or twice [baseValue] (10%) in a random empty cell.
  Tile? addRandomTile({bool isNew = true}) {
    final empty = emptyCells();
    if (empty.isEmpty) return null;
    final cell = empty[_random.nextInt(empty.length)];
    final value = _random.nextInt(10) == 0 ? baseValue * 2 : baseValue;
    final tile = Tile(id: _nextId++, value: value, row: cell.$1, col: cell.$2, isNew: isNew);
    tiles.add(tile);
    return tile;
  }

  /// Puts a tile at an exact cell. Used by tests to build a board.
  Tile place(int row, int col, int value) {
    final tile = Tile(id: _nextId++, value: value, row: row, col: col);
    tiles.add(tile);
    return tile;
  }

  Tile? tileAt(int row, int col) {
    for (final t in tiles) {
      if (t.row == row && t.col == col) return t;
    }
    return null;
  }

  List<(int, int)> emptyCells() {
    final cells = <(int, int)>[];
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (tileAt(r, c) == null) cells.add((r, c));
      }
    }
    return cells;
  }

  /// Slides every tile as far as it can towards [direction], merging equal
  /// neighbours once. A new tile is added only if something moved.
  MoveResult move(Direction direction) {
    final next = <Tile>[];
    final newGhosts = <Tile>[];
    var moved = false;
    var gained = 0;
    var merges = 0;

    for (var line = 0; line < size; line++) {
      // The cells of this row or column, starting at the edge we slide to.
      final cells = _lineCells(direction, line);
      final lineTiles = [
        for (final cell in cells) ?tileAt(cell.$1, cell.$2),
      ];

      var pos = 0;
      Tile? last; // the last tile placed in this line
      var lastWasMerged = false;
      for (final tile in lineTiles) {
        if (last != null && !lastWasMerged && last.value == tile.value) {
          // Two equal tiles collide: they become one tile worth double.
          final value = last.value * 2;
          final survivor = last.copyWith(value: value, merged: true);
          next[next.length - 1] = survivor;
          newGhosts.add(tile.copyWith(row: last.row, col: last.col, isNew: false, merged: false));
          gained += value;
          merges++;
          moved = true;
          last = survivor;
          lastWasMerged = true;
        } else {
          final cell = cells[pos++];
          final placed = tile.copyWith(row: cell.$1, col: cell.$2, isNew: false, merged: false);
          if (placed.row != tile.row || placed.col != tile.col) moved = true;
          next.add(placed);
          last = placed;
          lastWasMerged = false;
        }
      }
    }

    if (!moved) {
      // Nothing slid: keep the board as it is, with no new tile.
      return const MoveResult(moved: false, gained: 0, merges: 0);
    }

    tiles = next;
    ghosts = newGhosts;
    score += gained;
    addRandomTile();
    return MoveResult(moved: true, gained: gained, merges: merges);
  }

  /// True while at least one move can still change the board.
  bool canMove() {
    if (tiles.length < size * size) return true;
    for (final t in tiles) {
      final right = tileAt(t.row, t.col + 1);
      final down = tileAt(t.row + 1, t.col);
      if (right?.value == t.value || down?.value == t.value) return true;
    }
    return false;
  }

  bool get isGameOver => !canMove();

  List<(int, int)> _lineCells(Direction direction, int line) {
    final i = List.generate(size, (k) => k);
    return switch (direction) {
      Direction.left => [for (final k in i) (line, k)],
      Direction.right => [for (final k in i.reversed) (line, k)],
      Direction.up => [for (final k in i) (k, line)],
      Direction.down => [for (final k in i.reversed) (k, line)],
    };
  }
}
