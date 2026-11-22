import 'package:audioplayers/audioplayers.dart';

/// Bonus: short sound effects. The WAV files are made by tool/make_sounds.py.
abstract class Sounds {
  void play(String name);
}

/// Plays nothing. Used in tests and when the sound is switched off.
class SilentSounds implements Sounds {
  const SilentSounds();
  @override
  void play(String name) {}
}

class AssetSounds implements Sounds {
  final Map<String, AudioPlayer> _players = {};

  @override
  void play(String name) {
    final player = _players.putIfAbsent(name, () => AudioPlayer()..setPlayerMode(PlayerMode.lowLatency));
    // A sound must never stop the game, so any error is ignored.
    player.stop().then((_) => player.play(AssetSource('sounds/$name.wav'))).catchError((_) {});
  }
}
