# Manhattan rendering benchmark

From `examples/macos_standalone`, build the AOT benchmark and run it from this directory on Apple Silicon.

```sh
dart build cli -t tool/benchmark_downtown.dart -o build/flight-bench
build/flight-bench/bundle/bin/benchmark_downtown build/downtown-bench --images
```

The benchmark warms each pipeline, then rotates the order at each of 400 positions along the 40-second flight. Three sweeps alternate direction. Every variant uses the same camera, lights, traffic, terrain, water and 89 resident pages. The output directory contains `results.json` with individual samples and summaries. Add `--quick` for one 40-position sweep. Omit `--images` to skip saving JPEG previews. Raw RGB comparisons use the uncompressed render targets.

The renderer waits for each offscreen frame to finish before starting the next. GPU time comes from Metal command buffers. Encode time ends when the Dart draw call returns its future. Serial time includes the wait for GPU completion. None of these measure onscreen FPS. A separate untimed pass counts compacted mesh clusters for the main camera. With Hi-Z disabled the main and reflection draws share a combined visibility list. With Hi-Z enabled the main list also excludes clusters visible only in the reflection. The depth pass still processes the combined list.

The flight plays [generated sound](SOUND.md) during live profiles too. Add `--no-sound` to measure without it.

## Experiments

Use `--baseline` for the preceding terrain renderer. Add any flag to that baseline to isolate one change. `--all-optimizations` enables all five. Prefix a flag with `no-` to turn it off. Saved live profiles record the chosen options for playback. Older profiles use the original CPU selector.

| Switch | What changes |
| --- | --- |
| `--gpu-lod` | One Metal thread per building calculates projected diameter and writes a persistent GPU coverage buffer. The queue orders updates across frames. |
| `--narrow-fade` | Shrinks the half-width of the transition from 30% to 9% of the threshold. A 2.5% dead band holds the previous coverage during small camera movements. |
| `--simple-geometry` | Changes the threshold from 7.5% to 11.5% of viewport height and reduces 364 coarse roof outlines within a 10% area budget. Cluster padding and offsets stay fixed. Towers over 180 m retain the survey mesh. |
| `--material-lod` | Blends detailed reflections into a seven-sample height-field approximation from 180 to 310 m. From 340 to 520 m, switches to a filtered facade without room interiors. Distant glazing and trim can change. |
| `--hi-z` | Renders current opaque building depth, reduces 4, 16, 64 and 256 pixel blocks using reverse-Z minima and compacts a second indirect draw for the main camera. Fading buildings, trees, water and moving objects never act as occluders. |

```sh
dart run bin/main.dart --downtown --stats --baseline --gpu-lod
dart run bin/main.dart --downtown --stats --all-optimizations --no-hi-z
```

Rebuild `simple.bin.gz` with the [existing CityGML conversion](assets/SOURCES.md). The benchmark also exercises two combinations. `withoutHiZ` runs the first four changes together. `balanced` uses GPU selection, narrower fades and material LOD.

## Tree and ground detail

Within about 130 m the main view draws every tree with [one branching model](../../packages/scene_metal/lib/src/vegetation_patches.dart). Leaves shrink away one by one with distance while the others grow, so a crown keeps its density and outline. The distances scale with the height of the tree. Between 84 and 110 m the baked tree from the city mesh fills in behind it, before the last leaves go. Reflections keep the cheaper crown.

The ground below the drawn blades has its own turf texture with a ragged edge. Paved areas show small pavers. Both fade before they get finer than a pixel.

At 1920 × 1080 on this Mac, seven positions from 7 to 13 seconds took 14.1 to 16.6 ms of GPU time, compared with 11.9 to 14.6 ms before. Each value is the fastest of 16 offscreen frames, with other GPU work running at the time.

## Elm detail on the display before the tree update

The current 40-second flight slows down beside the trees. In one 1920 × 1080 run on an Apple M1 Pro on battery, the whole flight averaged 64.6 presented FPS (15.47 ms mean interval, 33.33 ms p95). The park pass from 7 to 13 seconds averaged 45.6 FPS. All 89 tiles remained resident. The route and power conditions differ from the measurements below, so these runs cannot isolate the cost of the new vegetation.

## LiDAR flight on the display before the elm update

```sh
dart run bin/main.dart --downtown --stats --preview --profile=build/lidar.json
```

With the [2017 terrain and vegetation](assets/SOURCES.md#lidar-and-vegetation), one 40-second, 1920 × 1080 flight on an Apple M1 Pro on AC power averaged 69.2 presented FPS. The mean presentation interval was 14.45 ms, the 95th percentile was 25.0 ms and the slowest interval was 70.8 ms. The park segment from 7 to 11 seconds averaged 65.7 FPS. All 89 tiles stayed resident. Four drawable timestamps were missing in the run including warm-up. Other workloads were active on this Mac.

Use the same revision for profiling and replay because the camera and assets changed. A smooth 60 FPS export replays sampled counters independently of video cadence. The earlier offscreen measurements below use a different route and terrain.

## Waterfront vegetation before the LiDAR update

Run `build/flight-bench/bundle/bin/benchmark_downtown build/park-bench --vegetation --images` to compare the original ground and baked trees (`bare`) against wind-driven grass and canopy detail (`planted`). Both modes use all five optimizations and the same new route. The current `parkGpuMs` covers 7 s up to 13 s. The historical table below used 7 s up to 11 s. Both cameras select patches independently, with coarser geometry in the reflection. The untimed cluster count covers meshlets only.

At 1920 × 1080 on an Apple M1 Pro, three interleaved sweeps produced 1,200 timed frames per mode, including 120 in the park. The Mac was running on battery with concurrent builds. These are offscreen Metal times, so compare the paired modes within this run.

| Mode | Mean GPU ms | p95 GPU ms | Park mean GPU ms | Rest of flight mean GPU ms |
| --- | ---: | ---: | ---: | ---: |
| Baked trees and ground | 11.074 | 17.858 | 9.441 | 11.256 |
| Animated vegetation and refined paths | 11.463 | 17.279 | 13.112 | 11.280 |

The extra GPU cost averaged 0.206, 0.238 and 0.720 ms in the successive sweeps. The 7–11 s segment accounts for most of the increase. Both modes saw outliers during concurrent builds, so the small difference in p95 is inconclusive. Both modes drew the same mean number of main-view meshlet clusters (6,075). Use `--no-vegetation` in the interactive demo to check the baked version.

## Apple M1 Pro results before the park detour

This run used the standalone AOT renderer at 1920 × 1080 on AC power. Each row covers 1,200 timed frames. The baseline uses the same terrain and vegetation, Scene CPU selection and the original wide fade. Each individual change was enabled on its own. Savings compare mean GPU time with the baseline. The median encode and serial columns reduce the influence of background load on the Mac.

| Mode | Mean GPU ms | GPU savings | p95 GPU ms | Median encode ms | Median serial ms | Main clusters |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline | 9.756 | — | 13.548 | 0.540 | 12.153 | 11,804 |
| GPU selection | 9.759 | −0.03% | 13.502 | 0.368 | 11.792 | 11,804 |
| Narrow fade and hysteresis | 9.446 | 3.18% | 13.009 | 0.543 | 11.721 | 11,536 |
| Simpler geometry | 9.751 | 0.05% | 13.430 | 0.520 | 12.165 | 11,463 |
| Material LOD | 9.286 | 4.81% | 12.326 | 0.543 | 11.390 | 11,804 |
| Current-frame Hi-Z | 9.312 | 4.55% | 12.520 | 0.605 | 11.690 | 6,783 |
| Balanced | 9.094 | 6.78% | 12.032 | 0.403 | 10.956 | 11,536 |
| All except Hi-Z | 8.902 | 8.75% | 11.570 | 0.389 | 10.728 | 11,143 |
| All five (default) | 8.811 | 9.69% | 11.309 | 0.430 | 10.665 | 6,369 |

All five together saved 10.81%, 8.72% and 9.54% GPU time in successive sweeps. The improvement varied across the route, from 13.72% over the opening water to 3.55% in the city and 19.50% on the return. Several changes reduce work on the same distant buildings. For example, adding Hi-Z to the other four saved only another 0.091 ms. Treat individual changes below 1% as inconclusive. The Mac was busy with other work, especially during the last sweep. Display cadence needs a separate visible-window run.

GPU selection reproduced the reference images at all nine sampled positions within rounding. Hi-Z alone changed at most a few pixels above an eight-level RGB difference per image. Different submission orders can change which coplanar surface wins. The narrower transitions, simpler geometry and distant materials change the image deliberately. Material LOD showed the largest differences, mainly in glazing and reflected light. Use `--no-material-lod` to retain full facade shading.
