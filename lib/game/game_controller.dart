import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'board.dart';
import 'sounds.dart';

/// Holds one game: the board, the current and best scores, and the options.
/// The UI listens to it and rebuilds after every move.
class GameController extends ChangeNotifier {
  GameController({required this.prefs, Sounds? sounds, this.random}) : _sounds = sounds ?? AssetSounds() {
    _size = prefs.getInt('size') ?? 4;
    _baseValue = prefs.getInt('base') ?? 2;
    _soundOn = prefs.getBool('sound') ?? true;
    restart();
  }

  final SharedPreferences prefs;
  final Sounds _sounds;
  /// Fixed in tests, so the new tiles land in the same cells every run.
  final Random? random;

  late Board board;
  late int _size;
  late int _baseValue;
  late bool _soundOn;
  int _best = 0;
  bool _keepPlaying = false;

  /// Bumped on every move, so tiles can replay their pop animation.
  int moveCount = 0;

  int get size => _size;
  int get baseValue => _baseValue;
  bool get soundOn => _soundOn;
  int get score => board.score;
  int get best => _best;
  bool get isGameOver => board.isGameOver;

  /// True when the target tile is reached, until the player taps "Keep going".
  bool get showWin => board.hasWon && !_keepPlaying;

  /// The best score is kept separately for each grid size and tile value.
  String get _bestKey => 'best_${_size}_$_baseValue';

  /// Starts a new game with 3 or 4 random tiles. The best score is kept.
  void restart() {
    board = Board(size: _size, baseValue: _baseValue, random: random)..start();
    _best = prefs.getInt(_bestKey) ?? 0;
    _keepPlaying = false;
    moveCount = 0;
    notifyListeners();
  }

  void move(Direction direction) {
    if (isGameOver || showWin) return;
    final wasWon = board.hasWon;
    final result = board.move(direction);
    if (!result.moved) return;
    moveCount++;

    // The best score follows the current score live while it is higher,
    // and is saved, so it is still there after the game is over.
    if (board.score > _best) {
      _best = board.score;
      _saveBest();
    }

    if (board.isGameOver) {
      _play('lost');
    } else if (!wasWon && board.hasWon) {
      _play('won');
    } else {
      _play(result.merges > 0 ? 'merge' : 'move');
    }
    notifyListeners();
  }

  /// Puts a prepared board in play. Used by tests.
  @visibleForTesting
  void load(Board prepared) {
    board = prepared;
    notifyListeners();
  }

  void keepPlaying() {
    _keepPlaying = true;
    notifyListeners();
  }

  /// Bonus: changes the grid size and starting tile value, then restarts.
  void setOptions({int? size, int? baseValue, bool? sound}) {
    _saveBest();
    if (sound != null) {
      _soundOn = sound;
      prefs.setBool('sound', sound);
    }
    final changed = (size != null && size != _size) || (baseValue != null && baseValue != _baseValue);
    if (size != null) {
      _size = size;
      prefs.setInt('size', size);
    }
    if (baseValue != null) {
      _baseValue = baseValue;
      prefs.setInt('base', baseValue);
    }
    if (changed) {
      restart();
    } else {
      notifyListeners();
    }
  }

  void _saveBest() {
    if (_best > (prefs.getInt(_bestKey) ?? 0)) prefs.setInt(_bestKey, _best);
  }

  void _play(String name) {
    if (_soundOn) _sounds.play(name);
  }
}
