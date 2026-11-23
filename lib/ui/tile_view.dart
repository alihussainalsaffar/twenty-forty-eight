import 'dart:math';

import 'package:flutter/material.dart';

import '../game/board.dart';
import 'palette.dart';

/// How long a tile takes to slide to its new cell.
const slideDuration = Duration(milliseconds: 200);

/// How long a new or merged tile takes: the slide, then the grow or pop.
const changeDuration = Duration(milliseconds: 420);

/// One tile. A new tile grows in after the others finish sliding. A merged
/// tile keeps its old number while it slides, then shows the doubled number
/// and "pops" (grows a little and shrinks back).
class TileView extends StatelessWidget {
  const TileView({super.key, required this.tile, required this.size, required this.base, required this.moveCount});

  final Tile tile;
  final double size;
  final int base;
  final int moveCount;

  @override
  Widget build(BuildContext context) {
    final face = _face(tile.value);
    if (!tile.isNew && !tile.merged) return face;

    // The part of the animation spent waiting for the slide to finish.
    final split = slideDuration.inMilliseconds / changeDuration.inMilliseconds;
    final before = tile.isNew ? const SizedBox.shrink() : _face(tile.value ~/ 2);

    return TweenAnimationBuilder<double>(
      // A new key on each move replays the animation.
      key: ValueKey('${tile.id}-${tile.value}-$moveCount'),
      tween: Tween(begin: 0, end: 1),
      duration: changeDuration,
      builder: (context, t, child) {
        if (t < split) return before;
        final p = (t - split) / (1 - split);
        final scale = tile.isNew
            ? Curves.easeOutBack.transform(p)
            : 1 + 0.2 * sin(pi * Curves.easeOut.transform(p));
        return Transform.scale(scale: scale, child: child);
      },
      child: face,
    );
  }

  Widget _face(int value) {
    final digits = value.toString().length;
    final fontSize = size * switch (digits) { 1 || 2 => 0.44, 3 => 0.36, 4 => 0.29, _ => 0.23 };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Palette.tile(value, base),
        borderRadius: BorderRadius.circular(size * 0.12),
        boxShadow: [
          BoxShadow(color: Palette.tile(value, base).withValues(alpha: 0.35), blurRadius: size * 0.12),
        ],
      ),
      child: Text(
        '$value',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: Palette.tileText(value, base),
        ),
      ),
    );
  }
}
