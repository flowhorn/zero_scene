# The park across the Hudson

Run these commands from `examples/macos_standalone` after the [usual setup](README.md#run).

```sh
dart run bin/main.dart --park --stats
dart run bin/main.dart --park --headless --time=0
```

The camera glides just above the grass for 40 seconds, then repeats. Use
`--time=12.5` to start at a particular second, `--4k` for 3840 × 2160,
or `--frames=120` to limit the windowed run. Headless mode writes
`.dart_tool/park.png`. The original flight still uses `--downtown`.

The optional `--stats` overlay measures drawable presentation intervals
and counts resident city tiles. GPU time sums the skyline and foreground
command buffers. A headless still has no display cadence, so the overlay
shows dashes. Omit `--stats` for a clean view.

## How the scene works

The lawn is an imagined viewpoint across the Hudson. The skyline is a
live render of the existing [Manhattan scene](README.md#downtown-flight)
at half the output width and height. The park and city share one camera.
The park uses local coordinates in metres so the blades stay stable as
the camera moves. The foreground owns its depth buffer and sits entirely
in front of the city.

[The park shader](assets/park.metal) grows the meadow from deterministic
seeds. The near field uses four segments per blade and the far field uses
two. Each blade bends from a fixed root. Flowers share the wind, with a
separate stem, leaves, petals and pollen disk.

The elm uses curved, tapered limbs with a flared root. Procedural bark
follows the length and circumference of each limb. Three generations of
shoots carry the leaves. They share a wind field so the foliage stays
attached when the branches bend. Early autumn colour varies by shoot.
Loose leaves start at swaying twig tips, roll in the wind and settle into
the grass. Release times wrap with the camera loop.

A four-sample depth pass resolves the overlapping strips, then a
depth-of-field filter softens the skyline and nearest tips.

[The GPU test](test/park_test.dart) holds the camera still while the wind
moves the blades and leaves. It also checks overlay compositing.
Run it with `dart test test/park_test.dart`. See [SOURCES.md](assets/SOURCES.md)
for city asset credits.
