# zero_scene

Run [Scene](https://github.com/bdero/flutter_scene) on Apple Silicon with Dart and Metal. The macOS host renders directly to a `CAMetalLayer`. The same renderer runs headlessly on the Dart VM for tests and benchmarks.

![Lower Manhattan from the Hudson rendered by the Metal backend](examples/macos_standalone/meshlets.png)

## Run the city

Use an Apple Silicon Mac with macOS 14 or newer, a recent Xcode selected with `xcode-select`, Git and the standalone Dart SDK. The example uses precompiled shader bundles. You can run it without installing Flutter or `impellerc`.

```sh
git clone https://github.com/hippolabs-org/zero_scene.git
cd zero_scene
dart run tool/bootstrap.dart
cd examples/macos_standalone
dart pub get
dart run bin/main.dart --waterfront
```

The first windowed launch downloads a checksum-pinned [Flutter Zero](https://github.com/knopp/flutter_zero) runtime. Add `--hot` for the debug runtime with automatic reload on save. Headless rendering uses the installed Dart VM directly.

The [waterfront](examples/macos_standalone/README.md#lower-manhattan) uses a standalone render graph, resident geometry, Metal argument buffers, compute culling and indexed indirect draws. It is an experimental path alongside the existing Scene renderer. The camera moves along the Hudson while a second pass renders the skyline reflected in the river.

From the same directory, try the orrery, the compute-driven field or the original synthetic city with temporal occlusion culling.

```sh
dart run bin/main.dart --hot
dart run bin/main.dart --gpu-driven --stress --fly
dart run bin/main.dart --city --instanced --visibility=temporal
dart run bin/main.dart --city --instanced --headless
```

The last command writes `.dart_tool/instancedcity.png`. See the [example guide](examples/macos_standalone/README.md) for the controls, verification steps and shader build.

## Benchmarks

Run these commands from `examples/macos_standalone`. The comparisons with Flutter GPU also require a Flutter SDK with macOS desktop support. The runners build release binaries and write measurements under `build/`.

| Experiment | Command |
| --- | --- |
| Lower Manhattan with direct drawing, whole parts and meshlets | `dart run tool/compare_meshlets.dart` |
| Scene workloads on Flutter GPU and Metal | `dart run tool/compare.dart` |
| InstancedMesh city with Dart and GPU culling | `dart run tool/compare_instanced_city.dart` |
| Six Metal visibility paths including LOD and Hi-Z, standalone Dart only | `dart run tool/compare_visibility.dart` |
| Heterogeneous city with indirect command buffers | `dart run tool/compare_skyline.dart` |
| Field with compaction and indirect draws | `dart run tool/compare_field.dart` |
| Individual draws from Dart, Flutter GPU, native encoding and pure Metal | `dart run tool/compare_draws.dart --batches` |
| Metal optimization switches | `dart run tool/compare_optimizations.dart` |
| Scene draw packets and rotating terrain | `dart run tool/compare_scene_packets.dart` |

Read the [benchmark methodology](examples/macos_standalone/README.md#compare-backends) before comparing throughput, CPU time and GPU duration. The [shared workloads](examples/stress_scenes/lib) run in the standalone host and the [Flutter control app](examples/stress_bench/lib).

## How this tracks Scene

This experiment started in [flutter_scene#790](https://github.com/bdero/flutter_scene/pull/790) at [1f9905a1](https://github.com/bdero/flutter_scene/commit/1f9905a1a5613aca3ac7cf90f84a057349e94f66). It keeps the upstream checkout clean.

- [third_party/flutter_scene](third_party/flutter_scene) pins upstream master at [246f7207](https://github.com/bdero/flutter_scene/commit/246f72079d7b437295581b0d3c41349d4f92ce38) using a Git submodule.
- [zero_scene_gpu](packages/zero_scene_gpu) imports the pinned internal GPU interfaces and supplies the experimental indexed draw helpers. These interfaces may change between upstream revisions.
- [zero_scene_renderer](packages/zero_scene_renderer) schedules render passes and partitions indexed geometry into meshlets in plain Dart.
- [scene_metal](packages/scene_metal/README.md) owns the Metal backend, native command encoder, macOS host and packaged shaders. Its [apple_metal dependency](https://github.com/hippolabs-org/dart-metal/commit/91ca3046c5057061b91f39f78b07ecc067627174) is pinned separately.
- [Bootstrap](tool/bootstrap.dart) extracts the pinned `scene3d` into an ignored directory under `packages/` and applies [the renderer patch](patches/scene3d.patch). Both benchmark hosts use this copy. The patch carries GPU instance culling, indirect draws, LOD and Hi-Z from the experiment. The depth sampling path is enabled only on this Metal backend.

When changing the upstream pin or patch, move the generated `packages/scene3d` aside, rerun bootstrap and run `dart pub get` in the example. Preserve renderer edits in the patch. [Regenerate the shader bundles](examples/macos_standalone/README.md#updating-the-shaders) when shader inputs change.

## License

[MIT](LICENSE). Includes code from Brandon DeRosier and the Scene contributors. See the [waterfront asset credits](examples/macos_standalone/assets/SOURCES.md) for the NYC data and sky photograph.
