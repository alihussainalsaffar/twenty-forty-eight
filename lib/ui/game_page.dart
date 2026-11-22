import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/board.dart';
import '../game/game_controller.dart';
import 'board_view.dart';
import 'options_sheet.dart';
import 'palette.dart';

/// The only screen: scores, the board, and the move buttons.
///
/// It works with swipes on the board, the arrow buttons (bonus), and the
/// keyboard arrows or WASD on the web build. Phones show everything in a
/// column; wide screens and tablets in landscape put the board on the left.
class GamePage extends StatelessWidget {
  const GamePage({super.key, required this.game});

  final GameController game;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.background,
      body: SafeArea(
        child: Focus(
          autofocus: true,
          onKeyEvent: _onKey,
          child: ListenableBuilder(
            listenable: game,
            builder: (context, _) => LayoutBuilder(builder: _layout),
          ),
        ),
      ),
    );
  }

  Widget _layout(BuildContext context, BoxConstraints box) {
    final wide = box.maxWidth > box.maxHeight * 1.15;
    if (wide) {
      const side = 260.0;
      // As tall as the screen, but leaving room for the side panel.
      final byHeight = box.maxHeight - 32;
      final byWidth = box.maxWidth - side - 24 - 32;
      final extent = (byHeight < byWidth ? byHeight : byWidth).clamp(160.0, 640.0);
      return Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SwipeArea(game: game, child: BoardView(game: game, extent: extent)),
            const SizedBox(width: 24),
            SizedBox(
              width: side,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [_Header(game: game), const SizedBox(height: 16), _ArrowPad(game: game)],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final width = box.maxWidth.clamp(0.0, 560.0);
    // As wide as the screen, but short enough to leave room for the
    // header and the arrow buttons on short screens.
    final extent = (width - 32 < box.maxHeight - 330 ? width - 32 : box.maxHeight - 330).clamp(160.0, 560.0);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: width - 32,
          child: Column(
            children: [
              _Header(game: game),
              const SizedBox(height: 16),
              _SwipeArea(game: game, child: BoardView(game: game, extent: extent)),
              const SizedBox(height: 16),
              _ArrowPad(game: game),
            ],
          ),
        ),
      ),
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.keyW => Direction.up,
      LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.keyS => Direction.down,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.keyA => Direction.left,
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.keyD => Direction.right,
      _ => null,
    };
    if (direction == null) return KeyEventResult.ignored;
    game.move(direction);
    return KeyEventResult.handled;
  }
}

/// Turns a swipe on the board into a move, and shows the win and game over
/// messages on top of the board.
class _SwipeArea extends StatefulWidget {
  const _SwipeArea({required this.game, required this.child});

  final GameController game;
  final Widget child;

  @override
  State<_SwipeArea> createState() => _SwipeAreaState();
}

class _SwipeAreaState extends State<_SwipeArea> {
  Offset _drag = Offset.zero;

  void _end() {
    final d = _drag;
    _drag = Offset.zero;
    if (d.distance < 20) return; // too short to be a swipe
    if (d.dx.abs() > d.dy.abs()) {
      widget.game.move(d.dx > 0 ? Direction.right : Direction.left);
    } else {
      widget.game.move(d.dy > 0 ? Direction.down : Direction.up);
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    return GestureDetector(
      key: const ValueKey('swipe-area'),
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) => _drag = Offset.zero,
      onPanUpdate: (d) => _drag += d.delta,
      onPanEnd: (_) => _end(),
      child: Stack(
        alignment: Alignment.center,
        children: [
          widget.child,
          if (game.isGameOver)
            _Overlay(
              title: 'Game over',
              subtitle: 'No more moves. Score ${game.score}, best ${game.best}.',
              buttons: [FilledButton.icon(onPressed: game.restart, icon: const Icon(Icons.refresh), label: const Text('Try again'))],
            )
          else if (game.showWin)
            _Overlay(
              title: 'You made ${game.board.target}!',
              subtitle: 'Score ${game.score}. Keep going for a higher score?',
              buttons: [
                FilledButton(onPressed: game.keepPlaying, child: const Text('Keep going')),
                OutlinedButton(onPressed: game.restart, child: const Text('New game')),
              ],
            ),
        ],
      ),
    );
  }
}

class _Overlay extends StatelessWidget {
  const _Overlay({required this.title, required this.subtitle, required this.buttons});

  final String title;
  final String subtitle;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 400),
        builder: (context, t, child) => Opacity(opacity: t, child: child),
        child: Container(
          decoration: BoxDecoration(color: Palette.background.withValues(alpha: 0.88), borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(title, textAlign: TextAlign.center, style: const TextStyle(color: Palette.text, fontSize: 30, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Palette.muted, fontSize: 15)),
              const SizedBox(height: 16),
              Wrap(spacing: 12, runSpacing: 8, alignment: WrapAlignment.center, children: buttons),
            ],
          ),
        ),
      ),
    );
  }
}

/// The title, the two scores, and the Restart and Options buttons.
class _Header extends StatelessWidget {
  const _Header({required this.game});

  final GameController game;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('Tile Merge', style: TextStyle(color: Palette.text, fontSize: 34, fontWeight: FontWeight.w900)),
              ),
            ),
            _ScoreBox(label: 'SCORE', value: game.score, valueKey: const ValueKey('score')),
            const SizedBox(width: 8),
            _ScoreBox(label: 'BEST', value: game.best, valueKey: const ValueKey('best')),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Swipe to join equal tiles and reach ${game.board.target}.  ${game.size}x${game.size} grid',
          style: const TextStyle(color: Palette.muted, fontSize: 13),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const ValueKey('restart'),
                style: FilledButton.styleFrom(backgroundColor: Palette.accent, foregroundColor: Palette.background),
                onPressed: game.restart,
                icon: const Icon(Icons.refresh),
                label: const Text('Restart'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('options'),
                style: OutlinedButton.styleFrom(foregroundColor: Palette.text),
                onPressed: () => showOptions(context, game),
                icon: const Icon(Icons.tune),
                label: const Text('Options'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ScoreBox extends StatelessWidget {
  const _ScoreBox({required this.label, required this.value, required this.valueKey});

  final String label;
  final int value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 72),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: Palette.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
          // The number flips in each time it changes.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
            child: Text('$value', key: valueKey, style: const TextStyle(color: Palette.text, fontSize: 20, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

/// Bonus: buttons that move the tiles, for players who prefer tapping.
class _ArrowPad extends StatelessWidget {
  const _ArrowPad({required this.game});

  final GameController game;

  @override
  Widget build(BuildContext context) {
    Widget arrow(Direction d, IconData icon, String tip) => IconButton.filledTonal(
          tooltip: tip,
          iconSize: 28,
          onPressed: () => game.move(d),
          icon: Icon(icon),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        arrow(Direction.up, Icons.keyboard_arrow_up, 'Move up'),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            arrow(Direction.left, Icons.keyboard_arrow_left, 'Move left'),
            const SizedBox(width: 56),
            arrow(Direction.right, Icons.keyboard_arrow_right, 'Move right'),
          ],
        ),
        arrow(Direction.down, Icons.keyboard_arrow_down, 'Move down'),
      ],
    );
  }
}
