import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_forty_eight/game/board.dart';

/// Writes the board as rows like "2 . . 4", to compare it easily.
List<String> rows(Board b) => [
      for (var r = 0; r < b.size; r++)
        [for (var c = 0; c < b.size; c++) b.tileAt(r, c)?.value.toString() ?? '.'].join(' '),
    ];

/// A board with these values in the first row and no other tiles.
Board withRow(List<int?> values, {int seed = 1}) {
  final b = Board(random: Random(seed));
  for (var c = 0; c < values.length; c++) {
    if (values[c] != null) b.place(0, c, values[c]!);
  }
  return b;
}

void main() {
  test('starts a 4x4 board with 3 or 4 tiles of 2 or 4', () {
    for (var seed = 0; seed < 50; seed++) {
      final b = Board(random: Random(seed))..start();
      expect(b.size, 4);
      expect(b.tiles.length, inInclusiveRange(3, 4));
      expect(b.tiles.every((t) => t.value == 2 || t.value == 4), isTrue);
      expect(b.score, 0);
      // No two tiles in the same cell.
      expect(b.tiles.map((t) => (t.row, t.col)).toSet().length, b.tiles.length);
    }
  });

  test('a tile slides as far as possible', () {
    final b = withRow([null, null, null, 2]);
    final tile = b.tileAt(0, 3)!;
    final result = b.move(Direction.left);
    expect(result.moved, isTrue);
    // The same tile (same id) is now against the left wall.
    expect(b.tileAt(0, 0)?.id, tile.id);
  });

  test('two equal tiles merge into one with double the value and add to the score', () {
    final b = withRow([2, 2, null, null]);
    final result = b.move(Direction.left);
    expect(b.tileAt(0, 0)?.value, 4);
    expect(result.gained, 4);
    expect(result.merges, 1);
    expect(b.score, 4);
  });

  test('a row of four 2s becomes two 4s', () {
    final b = withRow([2, 2, 2, 2]);
    b.move(Direction.left);
    expect(rows(b).first.split(' ').take(2), ['4', '4']);
    expect(b.score, 8);
  });

  test('a tile merges only once per move', () {
    final b = withRow([2, 2, 4, null]);
    b.move(Direction.left);
    // 2+2 makes 4, but that new 4 does not also join the other 4.
    expect(b.tileAt(0, 0)?.value, 4);
    expect(b.tileAt(0, 1)?.value, 4);
    expect(b.score, 4);
  });

  test('the tiles nearest the wall merge first', () {
    final b = withRow([2, 2, 2, null]);
    b.move(Direction.right);
    expect(b.tileAt(0, 3)?.value, 4);
    expect(b.tileAt(0, 2)?.value, 2);
  });

  test('up and down move columns', () {
    final b = Board(random: Random(3))
      ..place(3, 1, 8)
      ..place(1, 1, 8);
    b.move(Direction.up);
    expect(b.tileAt(0, 1)?.value, 16);
    final d = Board(random: Random(3))..place(0, 2, 4);
    d.move(Direction.down);
    expect(d.tileAt(3, 2)?.value, 4);
  });

  test('a new tile appears after each move, in an empty cell', () {
    final b = withRow([null, 2, null, null]);
    b.move(Direction.left);
    expect(b.tiles.length, 2);
    final added = b.tiles.firstWhere((t) => t.isNew);
    expect(added.value, anyOf(2, 4));
    expect((added.row, added.col), isNot((0, 0)));
  });

  test('a move that changes nothing adds no tile', () {
    final b = withRow([2, 4, null, null]);
    final result = b.move(Direction.left);
    expect(result.moved, isFalse);
    expect(b.tiles.length, 2);
  });

  test('merged tiles leave a ghost that slides into the merge cell', () {
    final b = withRow([null, 2, null, 2]);
    final right = b.tileAt(0, 3)!;
    final left = b.tileAt(0, 1)!;
    b.move(Direction.left);
    expect(b.ghosts.single.id, right.id);
    expect((b.ghosts.single.row, b.ghosts.single.col), (0, 0));
    expect(b.tileAt(0, 0)!.id, left.id);
    expect(b.tileAt(0, 0)!.merged, isTrue);
  });

  test('the game is over only when the grid is full and no neighbours match', () {
    final stuck = Board();
    const values = [
      [2, 4, 2, 4],
      [4, 2, 4, 2],
      [2, 4, 2, 4],
      [4, 2, 4, 2],
    ];
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        stuck.place(r, c, values[r][c]);
      }
    }
    expect(stuck.isGameOver, isTrue);
    for (final d in Direction.values) {
      expect(stuck.move(d).moved, isFalse);
    }

    final full = Board();
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        full.place(r, c, r == 0 && c < 2 ? 8 : values[r][c]);
      }
    }
    expect(full.isGameOver, isFalse); // the two 8s can still merge
  });

  test('bonus: other grid sizes and starting values', () {
    final b = Board(size: 6, baseValue: 4, random: Random(7))..start();
    expect(b.emptyCells().length + b.tiles.length, 36);
    expect(b.tiles.every((t) => t.value == 4 || t.value == 8), isTrue);
    expect(b.target, 4096);
    expect(Board().target, 2048);
  });
}
