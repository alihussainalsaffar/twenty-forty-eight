import 'dart:math';

import 'package:flutter/material.dart';

import '../game/board.dart';
import 'palette.dart';

/// How long a tile takes to slide to its new cell.
const slideDuration = Duration(milliseconds: 120);

/// One tile. A new tile grows in after the others finish sliding, and a
/// merged tile "pops" (grows a little and shrinks back).
class TileView extends StatelessWidget {
  const TileView({super.key, required this.tile, required this.size, required this.base, required this.moveCount});

  final Tile tile;
  final double size;
  final int base;
  final int moveCount;

  @override
  Widget build(BuildContext context) {
    final face = _face();
    if (!tile.isNew && !tile.merged) return face;

    return TweenAnimationBuilder<double>(
      // A new key on each move replays the animation.
      key: ValueKey('${tile.id}-${tile.value}-$moveCount'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      // Wait for the slide (the first ~45%) before showing the change.
      curve: const Interval(0.45, 1, curve: Curves.easeOut),
      builder: (context, t, child) {
        final scale = tile.isNew ? t : 1 + 0.18 * sin(pi * t);
        return Transform.scale(scale: scale, child: child);
      },
      child: face,
    );
  }

  Widget _face() {
    final digits = tile.value.toString().length;
    final fontSize = size * switch (digits) { 1 || 2 => 0.44, 3 => 0.36, 4 => 0.29, _ => 0.23 };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Palette.tile(tile.value, base),
        borderRadius: BorderRadius.circular(size * 0.12),
        boxShadow: [
          BoxShadow(color: Palette.tile(tile.value, base).withValues(alpha: 0.35), blurRadius: size * 0.12),
        ],
      ),
      child: Text(
        '${tile.value}',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: Palette.tileText(tile.value, base),
        ),
      ),
    );
  }
}
