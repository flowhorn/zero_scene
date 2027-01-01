import 'dart:async';
import 'dart:isolate';

import 'package:scene_audio/scene_audio.dart';
import 'package:scene_audio_soloud/scene_audio_soloud.dart';
import 'package:vector_math/vector_math.dart';

/// The ears of a camera, from its view and projection.
Ears cameraEars(Matrix4 viewProjection, Vector3 eye, [Vector3? velocity]) => (
  position: eye,
  // The bottom row measures depth, so it points where the camera looks.
  forward: viewProjection.getRow(3).xyz..normalize(),
  up: viewProjection.getRow(1).xyz..normalize(),
  velocity: velocity ?? Vector3.zero(),
);

/// Live sound for a windowed demo. It runs on an isolate of its own, because
/// calls into SoLoud wait while the audio thread mixes. A frame only sends
/// the time.
final class SceneSound {
  SceneSound._(this._times, this._done);

  /// Null when the demo runs silently: with `--no-sound`, headless, or on a
  /// Mac without an audio output. `--volume=0.5` plays at half the gain.
  ///
  /// [build] moves to the other isolate, so it must not capture anything that
  /// belongs to the renderer.
  static Future<SceneSound?> open(
    List<String> args,
    Soundscape Function() build,
  ) async {
    if (args.contains('--no-sound') || args.contains('--headless')) return null;
    final gain = args.where((a) => a.startsWith('--volume=')).firstOrNull;
    final volume = double.parse(gain?.split('=').last ?? '1');
    if (!(volume >= 0 && volume <= 1)) {
      throw ArgumentError.value(volume, 'volume', 'Expected 0 to 1');
    }
    final ready = ReceivePort(), exit = ReceivePort(), errors = ReceivePort();
    final done = exit.first.whenComplete(errors.close);
    // An error ends the isolate, not the demo.
    errors.listen((error) => print('Continuing without sound: ${error[0]}'));
    await Isolate.spawn(
      _play,
      (ready.sendPort, build, volume),
      onExit: exit.sendPort,
      onError: errors.sendPort,
      debugName: 'sound',
    );
    final times = await Future.any([ready.first, done]);
    ready.close();
    return times is SendPort ? SceneSound._(times, done) : null;
  }

  static Future<void> _play(
    (SendPort, Soundscape Function(), double) message,
  ) async {
    final (ready, build, volume) = message;
    final engine = await SoloudVmEngine.open();
    final times = ReceivePort();
    try {
      final player = await SoundscapePlayer.load(
        build(),
        engine,
        lead: SoloudVmEngine.latency,
      );
      player.volume = volume;
      ready.send(times.sendPort);
      await for (final seconds in times) {
        if (seconds == null) break;
        player.advance(seconds as double);
      }
      player.dispose();
    } finally {
      times.close();
      await engine.close();
    }
  }

  final SendPort _times;
  final Future<Object?> _done;

  void advance(double seconds) => _times.send(seconds);

  Future<void> close() {
    _times.send(null);
    return _done;
  }
}
