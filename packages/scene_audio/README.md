# scene_audio

Generated sounds and looping soundscapes for Scene's audio contract, in plain
Dart. The first users are the [park and the Manhattan
flight](../../examples/macos_standalone/SOUND.md).

- `Sounds` has wind, foliage, water, traffic, birds, footsteps and more. Every
  call gives the same samples.
- `renderLoop` and `renderOnce` build new sounds from a function of noise and
  time. A loop has no seam, because its filters arrive at the start in the
  state they have at the end.
- `Soundscape` lists the loops and timed cues of a scene that repeats.
  `SoundscapePlayer` follows it on any engine.
- `MixingAudioEngine` is a Scene `AudioEngine` that computes distance, panning
  and Doppler shift itself. A backend only has to play plain voices.
- `OfflineAudioEngine` mixes in memory, for files and tests.

```dart
final scape = Soundscape(
  seconds: 40,
  recipes: {'leaves': Sounds.leaves, 'robin': Sounds.robin},
  ears: (t) => (position: eye(t), forward: look(t), up: up, velocity: speed(t)),
  ambience: [
    Ambience('leaves', level: (t, _) => gust(t), position: (_, _) => tree),
  ],
  cues: [
    (time: 3, sound: 'robin', gain: .2, pitch: 1, position: tree, attenuation: null),
  ],
);
final mix = await renderSoundscape(scape);
await File('park.wav').writeAsBytes(encodeWav(mix));
```

## Limits

- Panning is left and right only. A sound behind the listener is not darker.
- Effects on a bus are accepted but have no influence.
- The offline engine reads only WAV files written by `encodeWav`.
