# scene_vegetation

This pure Dart package describes grass, trees, wind and levels of detail.
It uses [scene_groom](../scene_groom) for strand profiles and deterministic
sampling. Applications supply terrain, plant placement, lighting and rendering.

The [park](../../examples/macos_standalone/bin/park_grass.dart) uses
adjacent grass fields and a detailed elm. The [Manhattan flight](../../examples/macos_standalone/bin/downtown_foliage.dart)
places grass patches and tree crowns using the city's terrain data.

## Grass and trees

`grassField` gives any `StrandGrid` the meadow's taper and pigment range.
Use separate grids for adjacent lawns, or `GrassPatch` for two levels
of detail over the same ground. For a patch, sample `GrassPatch.rootAt`
with a stable patch ID. At coarse detail draw the first `patch.far.count`
indices, preserving a randomly chosen fine blade per coarse cell.

```dart
import 'package:scene_vegetation/scene_vegetation.dart';

void main() {
  final patch = GrassPatch();
  final root = patch.rootAt(17, patch: 71);
  final crown = TreeCrown();
  final radius = crown.radiusForHeight(13.6);
  final twig = spreadingElm.shoot(42, depth: 3);
  print((root.x, root.z, crown.centerHeight(radius), twig.tip));
}
```

`TreeCrown` describes inexpensive instanced trees. It converts between
measured height and crown radius and determines how many leaves stay
visible at distance. `VegetationLod` supplies the blend, fade and culling
distances for grass and crowns. `MeadowWind` controls spatial variation
and gust strength. The scene supplies the loop duration.

For an individual tree, `BranchingTree` combines cubic `TreeLimb` curves
with recursive shoots. `twigAt` maps each instance to its generation
and path. Call `shoot` to sample that same rest-pose curve in Dart.
The [Metal adapter](../scene_metal/lib/vegetation.dart) reconstructs these
curves in the vertex shader.

Run `dart pub get` and `dart test` here. Use `dart test -p node` to check the
same profiles on JavaScript. The [Metal test](../scene_metal/test/vegetation_test.dart)
compares grass roots and recursive shoots on the CPU and GPU.
