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
is a complete example. The experimental version 1 recipe uses UTF-8 JSON.
All listed fields are required. Unknown fields are ignored on read and
omitted on write. Invalid values and unsupported versions throw
`FormatException`.

| Field | Meaning |
| --- | --- |
| `format`, `version` | `"scene.groom"`, integer `1` |
| `grid` | Positive integer `columns` and `rows`, origin `x` and `z`, positive `width` and `depth`, unsigned 32-bit `firstSeed` |
| `profile` | Positive integer `segments`, positive `rootRadius` and `taperPower`, `tipRatio` in [0,1], signed `lean`, nonnegative `shortening`, nonnegative RGB triples `colorA` and `colorB` |
| `regions` | Nonempty ordered array. Every item has a unique `surface` name, positive integer `layers`, positive `length`, and `loft`, `clump`, `guardFraction`, `sheen` and `transmission` in [0,1] |

Lengths and radii use local model units. All numbers must be finite.
Each layer consumes one grid of consecutive seeds in row-major order.
The entire groom must fit in the unsigned 32-bit seed range. Reordering
regions or adding layers changes the seeds of later regions.

The host binds names to surfaces and interprets grid coordinates in
their local parameter domains. It supplies the root frames, comb directions,
deformation and lighting model. The file stores no geometry, animation,
shader source or individual curves. Authored guide curves and STR2 would
need a separate codec.
