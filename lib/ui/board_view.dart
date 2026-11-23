import 'package:flutter/material.dart';

import '../game/board.dart';
import '../game/game_controller.dart';
import 'palette.dart';
import 'tile_view.dart';

/// The grid. Each tile is an [AnimatedPositioned] keyed by its id, so when a
/// move gives it a new cell, Flutter slides it there smoothly.
class BoardView extends StatelessWidget {
  const BoardView({super.key, required this.game, required this.extent});

  final GameController game;
  final double extent;

  @override
  Widget build(BuildContext context) {
    final board = game.board;
    final n = board.size;
    final gap = extent * 0.1 / (n + 1);
    final cell = (extent - gap * (n + 1)) / n;
    double at(int i) => gap + i * (cell + gap);

    Widget positioned(Tile t) => AnimatedPositioned(
          key: ValueKey(t.id),
          duration: slideDuration,
          curve: Curves.easeOutCubic,
          left: at(t.col),
          top: at(t.row),
          width: cell,
          height: cell,
          child: TileView(tile: t, size: cell, base: board.baseValue, moveCount: game.moveCount),
        );

    return Container(
      key: const ValueKey('board'),
      width: extent,
      height: extent,
      decoration: BoxDecoration(color: Palette.board, borderRadius: BorderRadius.circular(gap * 2)),
      child: Stack(
        children: [
          for (var r = 0; r < n; r++)
            for (var c = 0; c < n; c++)
              Positioned(
                left: at(c),
                top: at(r),
                width: cell,
                height: cell,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: Palette.cell, borderRadius: BorderRadius.circular(cell * 0.12)),
                ),
              ),
          // Tiles that merged away slide under the tile they joined.
          for (final t in board.ghosts) positioned(t),
          for (final t in board.tiles) positioned(t),
        ],
      ),
    );
  }
}
