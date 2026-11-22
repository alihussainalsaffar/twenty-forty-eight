import 'dart:math';

import 'package:flutter/material.dart';

/// The game's own colours: a dark night board with bright tiles.
class Palette {
  static const background = Color(0xFF12141C);
  static const board = Color(0xFF1E2233);
  static const cell = Color(0xFF2A3047);
  static const panel = Color(0xFF262B3F);
  static const text = Color(0xFFF1F3FA);
  static const muted = Color(0xFF9AA2C0);
  static const accent = Color(0xFF3DDC97);

  static const _tiles = [
    Color(0xFF3DDC97), // base value
    Color(0xFF2EC4B6),
    Color(0xFF3A86FF),
    Color(0xFF5E60CE),
    Color(0xFF7B2CBF),
    Color(0xFFC77DFF),
    Color(0xFFF15BB5),
    Color(0xFFFF6B6B),
    Color(0xFFFF9F1C),
    Color(0xFFFFBF69),
    Color(0xFFFFD60A), // the target tile
  ];

  /// The tile's colour depends on how many times it has doubled from [base].
  static Color tile(int value, int base) {
    final level = (log(value / base) / ln2).round();
    if (level < _tiles.length) return _tiles[level];
    return const Color(0xFFFFFFFF);
  }

  /// Dark text on the light tiles, white text on the dark ones.
  static Color tileText(int value, int base) {
    return tile(value, base).computeLuminance() > 0.4 ? const Color(0xFF151826) : Colors.white;
  }
}
