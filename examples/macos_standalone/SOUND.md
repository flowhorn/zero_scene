# Generated sound

The [park](PARK.md) and the [downtown flight](README.md#downtown-flight) make
their sound from code at start-up. There are no recordings in the repository.

```sh
dart run bin/main.dart --park
dart run bin/main.dart --downtown --volume=0.5
dart run bin/main.dart --downtown --no-sound
```

Headless runs and the video recorder are silent. So is a Mac without an audio
output, where the demo prints the reason and carries on.

The first run builds SoLoud, which needs [CMake](https://cmake.org) on the
`PATH` and downloads four codec libraries with pinned checksums. It took about
a minute on an M1 Pro. Later runs reuse the library.

## Files without an audio device

```sh
dart run tool/render_sound.dart --park park.wav
dart run tool/render_sound.dart --park --dash dash.wav
dart run tool/render_sound.dart --downtown --time=14 --seconds=12 street.wav
```

The tool mixes the same scene in memory and gives the same file on every run.
To add sound to a full recording of the flight, run

```sh
ffmpeg -i flight.mp4 -i flight.wav -c:v copy -shortest flight-sound.mp4
```

## What you hear

[In the park](bin/park_sound.dart) steps and birds carry the scene. Each paw
print comes from the drawn pose, so a step sounds when that paw reaches the
ground. The puppy pants at rest and sniffs when its nose is down. Dash's steps
come from its foot planting. The wind and the elm follow `meadowGust`, the
function that bends the grass, and almost stop between gusts. The river and the
city are faint in the distance.

[Over Manhattan](bin/downtown_sound.dart) the camera carries the ears. Water
fades with height and distance from the river, and small waves reach the nearest
point of the sea wall. Airflow grows with speed. The cars and the ferry sound
from where the shader draws them, with a reduced Doppler shift because the
camera flies at up to 200 m/s. Streets, car horns, a siren, gulls and the park
trees have fixed places.

Both scenes repeat after 40 seconds, and `--time` starts sound and picture at
the same point.

## Loudness

Steady noise soon sounds like hiss, so the backgrounds are built from separate
events (single leaves, waves and passing cars) or swell and fade. They hold
almost nothing above 4 kHz. At the default volume the scenes measure:

| Scene | Loudness | Peak | Below 200 Hz | 200 Hz to 1 kHz | 1 to 4 kHz | Above 4 kHz |
| --- | --- | --- | --- | --- | --- | --- |
| Park, puppy | -31.6 LUFS | -12.9 dB | -38.2 dB | -41.0 dB | -40.2 dB | -60.8 dB |
| Park, Dash | -31.6 LUFS | -12.8 dB | -38.1 dB | -41.2 dB | -40.4 dB | -61.2 dB |
| Manhattan | -26.9 LUFS | -9.8 dB | -33.6 dB | -32.5 dB | -37.7 dB | -57.7 dB |

A test limits the level and the share of high frequencies. Check a change by
ear as well, since figures do not show whether it sounds good.

## How it works

[scene_audio](../../packages/scene_audio) generates the sounds and places them
around the listener. [scene_audio_soloud](../../packages/scene_audio_soloud)
plays them through Scene's own audio contract. The demos do all of this on a
separate isolate, because calls into SoLoud wait while it mixes. A frame only
sends the time.

SoLoud plays 16 voices at once. The loudest sounds get them, and a quiet loop
keeps its place until it is needed again.

Steps can be up to one audio buffer (43 ms) early or late, because
`termui_audio` fixes the buffer size. Each cue is sent early by the average
delay. Obstacles do not muffle a sound.

The tests work without an audio device.

```sh
dart test test/sound_test.dart
(cd ../../packages/scene_audio && dart test)
```

One of them, and `dart test` in `scene_audio_soloud`, also runs SoLoud when
there is an output, far below the level of hearing.

## Packages considered

| Package | Result |
| --- | --- |
| [termui_audio](https://pub.dev/packages/termui_audio) 0.11.0, MIT | Used. SoLoud for the Dart VM through a build hook. |
| [flutter_soloud](https://pub.dev/packages/flutter_soloud) 5.6.2, MIT | Needs the Flutter SDK. Its C++ code and bindings do not, but its Dart layer imports Flutter. |
| [flutter_scene_soloud](https://pub.dev/packages/flutter_scene_soloud) 0.3.1, MIT | Scene's backend on `flutter_soloud`, so it needs Flutter too. |
| [sound_recipes](https://pub.dev/packages/sound_recipes) 0.5.0-dev, MIT | The idea of sounds as small functions rendered to WAV at start-up. Needs Flutter. Its stock set is short game effects at 22 kHz, without outdoor ambience. |
| [lab_sound_ffi](https://pub.dev/packages/lab_sound_ffi) 0.0.1, BSD | Last released in 2022 for Dart 2. |
