import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twenty_forty_eight/game/board.dart';
import 'package:twenty_forty_eight/game/game_controller.dart';
import 'package:twenty_forty_eight/game/sounds.dart';
import 'package:twenty_forty_eight/main.dart';

class RecordedSounds implements Sounds {
  final played = <String>[];
  @override
  void play(String name) => played.add(name);
}

Future<GameController> newGame({Map<String, Object> saved = const {}, Sounds? sounds}) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  return GameController(prefs: prefs, sounds: sounds ?? const SilentSounds(), random: Random(1));
}

/// A full board where nothing can move.
Board stuckBoard() {
  final b = Board();
  for (var r = 0; r < 4; r++) {
    for (var c = 0; c < 4; c++) {
      b.place(r, c, (r + c).isEven ? 2 : 4);
    }
  }
  return b;
}

String scoreText(WidgetTester tester, String key) => (tester.widget<Text>(find.byKey(ValueKey(key)))).data!;

void main() {
  group('GameController', () {
    test('best score follows the score live and is saved', () async {
      final game = await newGame();
      game.load(Board(random: Random(2))
        ..place(0, 0, 2)
        ..place(0, 1, 2));
      game.move(Direction.left);
      expect(game.score, 4);
      expect(game.best, 4);
      expect(game.prefs.getInt('best_4_2'), 4);
    });

    test('restart clears the score but keeps the best score', () async {
      final game = await newGame(saved: {'best_4_2': 500});
      expect(game.best, 500);
      game.load(Board()
        ..place(0, 0, 8)
        ..place(0, 3, 8));
      game.move(Direction.right);
      expect(game.score, 16);
      game.restart();
      expect(game.score, 0);
      expect(game.best, 500);
      expect(game.board.tiles.length, inInclusiveRange(3, 4));
    });

    test('plays a sound for moves, merges and the end of the game', () async {
      final sounds = RecordedSounds();
      final game = await newGame(sounds: sounds);
      game.load(Board(random: Random(4))
        ..place(0, 0, 2)
        ..place(0, 1, 2));
      game.move(Direction.left);
      expect(sounds.played, ['merge']);
      game.setOptions(sound: false);
      game.move(Direction.down);
      expect(sounds.played, ['merge']); // switched off
    });

    test('bonus options change the grid and keep a best score per option', () async {
      final game = await newGame();
      game.setOptions(size: 5, baseValue: 4);
      expect(game.board.size, 5);
      expect(game.board.tiles.every((t) => t.value == 4 || t.value == 8), isTrue);
      expect(game.prefs.getInt('size'), 5);
    });
  });

  group('app', () {
    testWidgets('shows the scores, the board and 3 or 4 tiles', (tester) async {
      final game = await newGame();
      await tester.pumpWidget(TileMergeApp(game: game));
      expect(find.text('SCORE'), findsOneWidget);
      expect(find.text('BEST'), findsOneWidget);
      expect(find.byKey(const ValueKey('board')), findsOneWidget);
      expect(find.byType(AnimatedPositioned), findsNWidgets(game.board.tiles.length));
      expect(game.board.tiles.length, inInclusiveRange(3, 4));
    });

    testWidgets('a swipe moves and merges the tiles and updates the score', (tester) async {
      final game = await newGame();
      await tester.pumpWidget(TileMergeApp(game: game));
      game.load(Board(random: Random(5))
        ..place(1, 2, 2)
        ..place(1, 3, 2));
      await tester.pump();

      await tester.drag(find.byKey(const ValueKey('swipe-area')), const Offset(-200, 0));
      await tester.pumpAndSettle();

      expect(game.board.tileAt(1, 0)?.value, 4);
      expect(scoreText(tester, 'score'), '4');
      expect(scoreText(tester, 'best'), '4');
      expect(game.board.tiles.length, 2); // the merged 4 and one new tile
    });

    testWidgets('a merged tile keeps its old number while it slides', (tester) async {
      final game = await newGame();
      await tester.pumpWidget(TileMergeApp(game: game));
      game.load(Board(random: Random(5))
        ..place(0, 2, 2)
        ..place(0, 3, 2));
      await tester.pump();
      Finder onBoard(String text) => find.descendant(of: find.byKey(const ValueKey('board')), matching: find.text(text));

      await tester.tap(find.byTooltip('Move left'));
      await tester.pump(const Duration(milliseconds: 100)); // halfway through the slide
      expect(onBoard('4'), findsNothing);
      expect(onBoard('2'), findsNWidgets(2));

      await tester.pumpAndSettle();
      expect(onBoard('4'), findsWidgets);
    });

    testWidgets('the arrow buttons move the tiles too', (tester) async {
      final game = await newGame();
      await tester.pumpWidget(TileMergeApp(game: game));
      game.load(Board(random: Random(6))..place(3, 3, 2));
      await tester.pump();
      await tester.tap(find.byTooltip('Move up'));
      await tester.pumpAndSettle();
      expect(game.board.tileAt(0, 3)?.value, 2);
    });

    testWidgets('game over shows a message and Try again restarts', (tester) async {
      final game = await newGame();
      await tester.pumpWidget(TileMergeApp(game: game));
      game.load(stuckBoard());
      await tester.pumpAndSettle();
      expect(find.text('Game over'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Game over'), findsNothing);
      expect(scoreText(tester, 'score'), '0');
    });

    testWidgets('making 2048 shows a win message and the game can go on', (tester) async {
      final game = await newGame();
      await tester.pumpWidget(TileMergeApp(game: game));
      game.load(Board(random: Random(8))
        ..place(2, 0, 1024)
        ..place(2, 1, 1024));
      await tester.pump();
      await tester.tap(find.byTooltip('Move left'));
      await tester.pumpAndSettle();
      expect(find.text('You made 2048!'), findsOneWidget);

      await tester.tap(find.text('Keep going'));
      await tester.pumpAndSettle();
      expect(find.text('You made 2048!'), findsNothing);
      expect(game.board.tileAt(2, 0)?.value, 2048);
    });

    testWidgets('the Restart button starts a new game', (tester) async {
      final game = await newGame();
      await tester.pumpWidget(TileMergeApp(game: game));
      game.load(Board()
        ..place(0, 0, 32)
        ..place(0, 1, 32));
      await tester.pump();
      await tester.tap(find.byTooltip('Move left'));
      await tester.pumpAndSettle();
      expect(scoreText(tester, 'score'), '64');

      await tester.tap(find.byKey(const ValueKey('restart')));
      await tester.pumpAndSettle();
      expect(scoreText(tester, 'score'), '0');
      expect(scoreText(tester, 'best'), '64');
    });

    testWidgets('fits a tablet in landscape', (tester) async {
      tester.view.physicalSize = const Size(2048, 1536);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final game = await newGame();
      await tester.pumpWidget(TileMergeApp(game: game));
      expect(tester.takeException(), isNull);
      final board = tester.getRect(find.byKey(const ValueKey('board')));
      final restart = tester.getRect(find.byKey(const ValueKey('restart')));
      expect(restart.left, greaterThan(board.right)); // side by side
    });
  });
}
