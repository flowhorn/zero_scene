# scene_formats_groom

Optional pure Dart codecs for [scene_groom](../scene_groom). The runtime
can construct grooms directly without a file reader. Each format has a
byte-oriented library so it also works on the web and in an asset build.

## Procedural surface groom

```dart
import 'dart:typed_data';

import 'package:scene_formats_groom/groom.dart';

Uint8List roundTrip(Uint8List bytes) {
  final coat = readGroom(bytes);
  final root = coat.rootAt(0);
  print('${root.region.surface} at (${root.x}, ${root.z})');
  return writeGroom(coat);
}
```

[puppy.groom.json](../../examples/macos_standalone/assets/puppy.groom.json)
is a complete version 2 example. The codec accepts UTF-8 JSON recipes.
Both versions require the fields below. Unknown fields are ignored on read and
omitted on write. Invalid values and unsupported versions throw
`FormatException`.

| Field | Meaning |
| --- | --- |
| `format`, `version` | `"scene.groom"`, integer `1` or `2` |
| `grid` | Positive integer `columns` and `rows`, origin `x` and `z`, positive `width` and `depth`, unsigned 32-bit `firstSeed` |
| `profile` | Positive integer `segments`, positive `rootRadius` and `taperPower`, `tipRatio` in [0,1], signed `lean`, nonnegative `shortening`, nonnegative RGB triples `colorA` and `colorB` |
| `regions` | Nonempty ordered array. Every item has a unique `surface` name, positive integer `layers`, positive `length`, and `loft`, `clump`, `guardFraction`, `sheen` and `transmission` in [0,1] |

Lengths and radii use local model units. All numbers must be finite.
Each layer consumes one grid of consecutive seeds in row-major order.
The entire groom must fit in the unsigned 32-bit seed range. Reordering
regions or adding layers changes the seeds of later regions.

## Mesh guides in version 2

A version 2 file adds a required `topology` string identifying the mesh
layout. Changing the vertex order requires rebinding. A region can include
`undercoatLayers` from zero to its layer count and an array of `guides`.
The first layers form the undercoat. Both fields default to empty or zero.
A guide is one cubic Bézier with its first point fixed at its root.

```json
{
  "triangle": [695, 727, 696],
  "weights": [0.34, 0.33, 0.33],
  "first": [0.23, 0.18, 0],
  "second": [0.66, 0.25, 0.04],
  "tip": [1.14, 0.2, 0.01]
}
```

The triangle contains three distinct zero-based vertex indices local to
the surface. Barycentric weights are nonnegative and sum to one. Each
control triple is an offset in strand lengths along the comb, surface normal
and their perpendicular (normal cross comb). The host checks topology and
face membership, supplies skinning and shading, and decides how to sample
the grid. The writer emits version 2 when the groom has a topology and
version 1 otherwise. Neither version embeds mesh data or dense strand
buffers. STR2 and interchange with external grooming tools remain open.
