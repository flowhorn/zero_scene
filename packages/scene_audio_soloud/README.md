# scene_audio_soloud

Plays [scene_audio](../scene_audio) through [SoLoud](https://solhsa.com/soloud/)
on the Dart VM. SoLoud comes from
[termui_audio](https://pub.dev/packages/termui_audio), which builds it with a
Dart build hook. Flutter apps should use Scene's `flutter_scene_soloud`.

```dart
final engine = await SoloudVmEngine.open();
final player = await SoundscapePlayer.load(
  scape,
  engine,
  lead: SoloudVmEngine.latency,
);
// Every frame.
player.advance(seconds);
```

Building needs CMake and, once, a network connection. The output buffer is
fixed at 2,048 samples, and sounds start on a buffer boundary. SoLoud plays 16
voices at once. The engine gives them to the loudest loops and drops a single
sound only when everything else is louder.
