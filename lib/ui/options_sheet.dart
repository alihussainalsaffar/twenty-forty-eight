import 'package:flutter/material.dart';

import '../game/game_controller.dart';

/// Bonus: game options. Changing the grid size or the tile value starts a
/// new game; each combination has its own best score.
void showOptions(BuildContext context, GameController game) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => ListenableBuilder(
      listenable: game,
      builder: (context, _) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Options', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              const Text('Grid size'),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                key: const ValueKey('size-picker'),
                showSelectedIcon: false,
                segments: [for (final n in [3, 4, 5, 6]) ButtonSegment(value: n, label: Text('${n}x$n'))],
                selected: {game.size},
                onSelectionChanged: (s) => game.setOptions(size: s.first),
              ),
              const SizedBox(height: 16),
              const Text('Starting tiles (difficulty)'),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                key: const ValueKey('base-picker'),
                showSelectedIcon: false,
                segments: [
                  for (final b in [2, 4, 8]) ButtonSegment(value: b, label: Text('$b and ${b * 2}')),
                ],
                selected: {game.baseValue},
                onSelectionChanged: (s) => game.setOptions(baseValue: s.first),
              ),
              const SizedBox(height: 4),
              Text(
                'Bigger starting tiles need a bigger final tile: ${game.board.target}.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sound effects'),
                value: game.soundOn,
                onChanged: (v) => game.setOptions(sound: v),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
