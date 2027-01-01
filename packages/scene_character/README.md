# scene_character

Movement for rigged characters, on top of Scene's nodes and animation clips.
The first use is [Dash in the park](../../examples/macos_standalone/PARK.md#dash).
The package doesn't depend on a renderer, so it should also work in Flutter.

- `GaitBlend` plays an idle clip and any number of gaits from one speed. The
  gaits share a phase, so they must start on the same foot.
- `measureGait` reads the ground speed of a gait from its standing feet.
- `FootPlanter` holds standing feet in place on uneven ground, moves the body
  so the legs can reach and tilts the feet to the slope.
- `solveTwoBone` is the IK solver on its own.

```dart
final blend = GaitBlend(
  model,
  idle: idle,
  gaits: [
    (animation: walk, speed: walkSpeed),
    (animation: run, speed: runSpeed),
  ],
);

// Every frame, after moving the root. Gait speeds are in model units.
blend.update(seconds, speed / scale);
feet.update(seconds, speed);
```

## Limits

- Clips must be animated in place, facing +Z, with +Y up.
- Legs need three joints from hip to ankle, plus a toe joint. Four-legged
  animals with more leg joints need another solver.
- There is no root motion, additive layer or retargeting between rigs yet.
