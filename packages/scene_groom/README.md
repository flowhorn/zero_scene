# scene_groom

This experimental Dart package describes procedural strands. It has no
runtime dependencies. The first use is the [riverside meadow](../../examples/macos_standalone/PARK.md).

A `StrandGrid` places one root in each cell of a local XZ rectangle. The
row-major index plus `firstSeed` identifies that strand across frames. A
`StrandSet` pairs those roots with a shared profile for tapered ribbons.
The caller supplies length, heading, bend, radius scale and pigment at
sampling time. Each segment adds a pair of vertices to the strip.

```dart
import 'package:scene_groom/scene_groom.dart';

void main() {
  final field = StrandSet(
    roots: StrandGrid(columns: 32, rows: 32, x: 0, z: 0, width: 1, depth: 1),
    segments: 4,
    rootRadius: .004,
    tipRatio: .02,
    taperPower: 1.65,
    lean: .09,
    shortening: .26,
    colorA: (.052, .31, .16),
    colorB: (.535, .72, .155),
  );
  final tip = field.sample(7, field.segments, length: .15, bend: (.3, .1));
  print((tip.x, tip.y, tip.z, tip.radius));
}
```

Use `rootAt` and `sample` for random access, tests and reference geometry.
For culling, call `bounds` with limits that include wind and width variation.
The [park adapter](../../examples/macos_standalone/bin/park_grass.dart)
specializes the Metal shader at layer creation. The GPU evaluates the same
profile from vertex and instance IDs. The park owns its wind, lighting,
height distribution and choice of near and far fields.

## Surface grooms

A `SurfaceGroom` pairs a shared `StrandSet` with ordered `GroomRegion` entries.
A region names an animated surface and assigns it one or more root layers,
a rest length, loft, clump strength, guard hair fraction, sheen and transmission.
`groom.rootAt(index)` resolves the region, seed and jittered domain coordinates.
The calling app maps these coordinates onto a surface and supplies the
comb direction. The [park puppy](../../examples/macos_standalone/PARK.md)
uses longitude and sine latitude on moving patches.

Apps can build these objects directly or use the optional
[scene_formats_groom](../scene_formats_groom) reader and writer.
### Attaching to animated triangles

Store a `TriangleBinding` per root and call `resolve` with the current
skinned positions to follow a deforming triangle. The vertex order must
match the rest mesh. Bind each `GroomGuide` to a triangle on the same
surface. Build a `GuideField` per region with rest positions and use
`controlsAt` to interpolate the curve at each rest root. Store those
controls once. At draw time, transform the local curve and its derivative
with the deformed root frame. See [the puppy binding code](../../examples/macos_standalone/bin/park_skin.dart)
for an example that packs bindings for a GPU instead of resolving them in Dart.

This package supplies the attachment and interpolation math. The host
supplies the mesh, rig, animation and renderer. Physical fur simulation and
a Flutter GPU renderer remain future work.

Run `dart pub get` and `dart test` here to check the strand math. Use
`dart test -p node` to check the seed sequence on JavaScript as well.
