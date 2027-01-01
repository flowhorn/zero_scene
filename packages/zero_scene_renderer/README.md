# zero_scene_renderer

This package contains the pure Dart parts of the [waterfront demo](../../examples/macos_standalone/README.md#lower-manhattan). Run `dart pub get` and `dart test` here without Metal or Flutter.

## Render graph

Create a `RenderGraph<Frame>` with a backend-specific frame type. Declare imported resources for external inputs, regular handles for values produced by passes and `buffer(name, bytes)` for scratch storage. Give each version of a value its own handle. Every pass has one or more distinct outputs. Calling `compile(outputs)` resolves the required producers, rejects cycles and removes unused passes.

Allocate `plan.bufferSizes` once for each in-flight frame. Resolve each scratch handle with `plan.slot(handle)`. Buffers can share a slot after the previous value's last read. A pass cannot alias its input and output and requested outputs remain live through the end. `plan.encode(frame)` runs callbacks in dependency order. A backend is responsible for command submission, synchronization and resource lifetime on one queue.

## Clustered geometry

`MeshletGeometry` partitions a uint32 indexed triangle list under vertex and triangle limits. It preserves triangle order, so group spatially related triangles together at authoring time. Each meshlet stores a shared index range, center and half-extents. `MeshletScene` copies the geometry inputs, instance records, material palette and optional custom attributes into immutable arrays.

[MetalMeshletRenderer](../scene_metal/lib/src/meshlet_renderer.dart) uploads one shared mesh and its instances, builds argument buffers and evaluates transforms on the GPU. Its compute kernel tests oriented cluster bounds against the main camera and optional reflection, compacts instance IDs and feeds indexed Metal indirect commands. Every cluster reserves one ID per instance per frame. Inspecting IDs is optional and happens only after completion.

The implementation uses indexed triangle draws on Apple Silicon. It has no hardware mesh shader requirement. Custom vertex shaping must remain inside each source cluster's bounds. The experimental renderer has its own entry point and leaves Scene's normal `InstancedMesh` path unchanged.
