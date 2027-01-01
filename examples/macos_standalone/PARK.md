# The park across the Hudson

Run these commands from `examples/macos_standalone` after the [usual setup](README.md#run).

```sh
dart run bin/main.dart --park --stats
dart run bin/main.dart --park --headless --time=14.2
dart run bin/main.dart --park --no-puppy
dart run bin/main.dart --park --dash
```

The camera glides just above the grass for 40 seconds, then repeats. Use
`--time=12.5` to start at a particular second, `--4k` for 3840 × 2160,
or `--frames=120` to limit the windowed run. Headless mode writes
`.dart_tool/park.png`. The original flight still uses `--downtown`.

The optional `--stats` overlay measures drawable presentation intervals
and counts resident city tiles. GPU time sums the skyline and foreground
command buffers. A headless still has no display cadence, so the overlay
shows dashes. Omit `--stats` for a clean view.

The wind, birds and footsteps are [generated](SOUND.md). Add `--no-sound` to
turn them off.

## Puppy

The puppy follows a 40-second route with three pauses. Try `--time=14.2`
for a close view of the head tilt or `--time=6.7` for the running gait.
Use `--no-puppy` to skip the puppy shaders, paw interaction and shadow.

[The route](bin/park_puppy.dart) uses cubic interpolation. Each paw has
a sequence of world-space landing points along the path. It holds a
point during stance and swings to the next one on recovery. The shoulders
and hips rock out of phase. The puppy leans into turns, bows, bounds over
the grass and lowers its nose to sniff. The grass bends and darkens near
the dog.

The [coat recipe](assets/puppy.groom.json) loads through the optional
[scene_formats_groom](../../packages/scene_formats_groom) codec. Its
[scene_groom](../../packages/scene_groom) profile covers 23 named surfaces
with 36 layers of 2,304 roots each. Edit the region lengths, loft, clump
strength, guard hair fraction, sheen or transmission and restart the demo
to rebuild the shader. The grass keeps its existing in-memory profiles.
With `--no-puppy` the renderer skips the coat asset and all puppy draws.

[assets/puppy.glb](assets/puppy.glb) holds one closed skin of 37,882
vertices and 75,760 triangles on 27 joints. Scene imports the skeleton and
the weights. [The rig](bin/park_puppy_rig.dart) turns the route, gait and
gestures into joint transforms each frame. Two-bone IK from
[scene_character](../../packages/scene_character) bends the legs so the paws
meet their footprints. The longest strides are beyond the legs' natural
reach, so the bones stretch, by up to 30% for a moment.

At load time [the binder](bin/park_skin.dart) spreads each region's strands
evenly by area. Neighbouring regions blend across their borders, which are
tighter around the muzzle to keep the long head fur off it. The coat file
names the mesh it was made for and anchors 48 cubic guides to triangles. The
binder mixes the guides by inverse squared distance within each region.
Clumps are measured along the skin, so hair on an ear cannot join the cheek
behind it. Each strand and whisker keeps three vertices, barycentric weights
and its finished curve. The 96-byte records occupy about 7.6 MiB.

The [puppy shader](assets/puppy.metal) skins the mesh in a Metal compute
pass. The skin and coat read the same positions. Each strand uses the
interpolated normal and comb to orient its curve. Nearby tips gather around
a shared vertex. Five of the 36 layers provide shorter, softer underfur.
Eyes, lids, nose, tongue, collar and tag are small procedural shapes that
ride on the head and collar joints. See [the fur notes](FUR.md) for
reference material and limits.

### Changing the body

[tool/puppy/shape.dart](tool/puppy/shape.dart) describes the puppy as
blended solids with colours, fur directions and joint weights.
[tool/puppy/surface.dart](tool/puppy/surface.dart) turns them into a mesh.
After editing the shape, run

```sh
dart run tool/build_puppy.dart
```

It rewrites `puppy.glb` and, when the triangles change, moves the guides in
`puppy.groom.json` to the nearest skin. It stops if the mesh is not a closed
surface. Running it again without changes gives identical files. The tangents
in the GLB hold the fur direction, and the first texture coordinate holds
the coat region.

## Dash

`--dash` replaces the puppy with the rigged Dash model from the Scene
examples. Dash idles, walks and runs laps on a worn track over small mounds.
Try `--time=24` for a close view while it stands still or `--time=12` for
the run. [assets/dash.glb](assets/dash.glb) links into the Scene submodule.

Scene loads the skeleton, skin and clips. The reusable movement lives in
[scene_character](../../packages/scene_character). It mixes the clips by
speed, holds each standing foot in place, tilts it to the slope and bends
the leg with two-bone IK. [The park adapter](bin/park_dash.dart) supplies
the route, the mounds and the joint names.

The pose is simulated in steps of up to 1/120 second. `--time` plays a
two-second run-up first, so the feet have settled in a still image.

[The shader](assets/dash.metal) skins 6,047 vertices in one compute pass
with Scene's weights. Dash shares the depth buffer with the grass, so blades
can cover its feet. The mounds are generated for Dart and Metal from one
list, which keeps the feet and the visible ground together.

[The tests](test/dash_test.dart) follow both feet through the whole loop.
Dash does not lean into turns, and a standing foot can still swivel while
the body turns.

## How the scene works

The lawn is an imagined viewpoint across the Hudson. The skyline is a
live render of the existing [Manhattan scene](README.md#downtown-flight)
at half the output width and height. The park and city share one camera.
The park uses local coordinates in metres so the blades stay stable as
the camera moves. The foreground owns its depth buffer and sits entirely
in front of the city.

[The grass settings](bin/park_grass.dart) define two fields using the
shared [scene_vegetation](../../packages/scene_vegetation) grass profile. The near field
has 201,600 blades with four segments each. The far field has 115,200
broader blades with two segments each. Each field supplies both the draw
counts and the constants for its Metal vertex function.

[The park shader](assets/park.metal) evaluates each blade from its stable
root and the current wind. The renderer still issues two instanced grass
draws with no per-frame strand uploads. Flowers share the wind, with a
separate stem, leaves, petals and pollen disk.

The [elm model](../../packages/scene_vegetation/lib/src/tree.dart) defines 24 curved, tapered limbs. The park places the tree, leans the crown toward the camera and adds a flared root. Procedural bark
follows the length and circumference of each limb. Three generations of
shoots carry the leaves. They share a wind field so the foliage stays
attached when the branches bend. Early autumn colour varies by shoot.
Loose leaves start at swaying twig tips, roll in the wind and settle into
the grass. Release times wrap with the camera loop.

A four-sample depth pass resolves the overlapping strips, then a
depth-of-field filter softens the skyline and nearest tips.

[The GPU test](test/park_test.dart) holds the camera still while the wind
moves the blades and leaves. It also checks overlay compositing, the
puppy's mesh, weights and hair roots, and that its paws stay planted.
Run it with `dart test test/park_test.dart`. See [SOURCES.md](assets/SOURCES.md)
for city asset credits.
