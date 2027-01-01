import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:scene_metal/scene_metal.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zero_scene_gpu/gpu_backend.dart' as gpu;

import 'downtown.dart';
import 'downtown_stats.dart';
import 'park_grass.dart';

// An illustrative riverside lawn opposite Lower Manhattan, above the waves.
// Use a local frame for the grass so its millimetre-wide tips stay stable.
final _lawn = Vector3(320, 4.2, 1320);

({MeshletCamera city, Float32List lawn}) parkCamera(double seconds) {
  final a = 2 * math.pi * (seconds % flightSeconds) / flightSeconds;
  final eye = Vector3(
    .87 * math.sin(a),
    .32 + .064 * (1 - math.cos(a)),
    1.15 * math.cos(a),
  );
  final yaw = -.145 - .082 * math.sin(a);
  final look = Vector3(
    math.sin(yaw),
    .017 + .032 * math.sin(2 * a),
    -math.cos(yaw),
  );
  final vp = makePerspectiveMatrix(.76, 16 / 9, .035, 4500)
    ..multiply(makeViewMatrix(eye, eye + look, Vector3(0, 1, 0)));
  final city = MeshletCamera(
    viewProjection: Matrix4.copy(vp)..translateByVector3(-_lawn),
    eye: eye + _lawn,
    seconds: seconds,
  );
  vp.setRow(2, (vp.getRow(3) - vp.getRow(2)) * .5);
  final lawn = Float32List(20)
    ..setAll(0, vp.storage)
    ..setAll(16, eye.storage)
    ..[19] = seconds % flightSeconds;
  return (city: city, lawn: lawn);
}

Future<MetalStrandLayer> meadow(
  MetalBackend backend,
  int width,
  int height,
) async {
  final source = await backend.assets.load('assets/park.metal');
  return MetalStrandLayer(
    backend,
    width,
    height,
    source: utf8.decode(Uint8List.sublistView(source)) + parkGrassShader,
    batches: [
      for (final entry in parkGrass.entries)
        (
          vertex: entry.key,
          vertices: entry.value.verticesPerStrip,
          count: entry.value.count,
        ),
      // Each of the 24 curves has 20 rings of quads. The final 16
      // split four ways three times, with 32 leaves per terminal shoot.
      (vertex: 'branches', vertices: 42, count: 24 * 20),
      (vertex: 'twigs', vertices: 8, count: 16 * (4 + 16 + 64)),
      (vertex: 'leaves', vertices: 8, count: 16 * 64 * 32),
      (vertex: 'fallingLeaves', vertices: 14, count: 64),
      (vertex: 'flowers', vertices: 10, count: 720 * 16),
    ],
  );
}

Future<void> runPark(MetalBackend backend, List<String> args) async {
  final uhd = args.contains('--4k');
  final width = uhd ? 3840 : downtownWidth,
      height = uhd ? 2160 : downtownHeight;
  String? option(String key) =>
      args.where((a) => a.startsWith('--$key=')).firstOrNull?.split('=').last;
  final start = double.parse(option('time') ?? '0');
  // The lens defocuses the skyline, so it only needs half linear resolution.
  final city = await Downtown.load(
    backend,
    width: width ~/ 2,
    height: height ~/ 2,
    stream: args.contains('--stream'),
  );
  final backdrop = backend.context.createTexture(
    .devicePrivate,
    width ~/ 2,
    height ~/ 2,
  );
  final stats = DisplayStats();
  final hud = args.contains('--stats')
      ? FlightOverlay(backend, width, height)
      : null;
  MetalStrandLayer? layer;
  try {
    final grass = layer = await meadow(backend, width, height);
    await city.warmUp(backdrop, parkCamera(start).city);
    Future<void> draw(gpu.Texture color, Duration elapsed) async {
      final camera = parkCamera(start + elapsed.inMicroseconds / 1e6);
      Future<void> drawCity() => city.renderer.draw(backdrop, camera.city);
      Future<void> drawPark() =>
          grass.draw(color, backdrop, camera.lawn, overlay: hud?.texture);
      if (hud == null) {
        await drawCity();
        return drawPark();
      }
      hud.update(stats.snapshots);
      // Each timing scope captures only synchronously submitted commands.
      final skyline = backend.timeGpuWork(drawCity);
      await skyline.result;
      final lawn = backend.timeGpuWork(drawPark);
      await lawn.result;
      final a = skyline.timing.elapsed, b = lawn.timing.elapsed;
      stats.complete(
        elapsed,
        a == null || b == null ? null : a + b,
        city.renderer.residentPages,
      );
    }

    if (args.contains('--headless')) {
      final target = backend.context.createTexture(
        .devicePrivate,
        width,
        height,
      );
      try {
        await draw(target, Duration.zero);
        final data = await backend.readTextureAsync(target);
        final image = img.Image.fromBytes(
          width: width,
          height: height,
          bytes: data.buffer,
          numChannels: 4,
        );
        final file = File('.dart_tool/park.png');
        await file.writeAsBytes(img.encodePng(image));
        print('Rendered ${file.path}');
      } finally {
        backend.host.releaseTexture(target);
      }
    } else {
      await runMetalWindow(
        backend: backend,
        title: 'Manhattan • Across the Hudson',
        width: width,
        height: height,
        draw: draw,
        onPresented: hud == null ? null : stats.presented,
        frameLimit: int.tryParse(option('frames') ?? ''),
        maxFramesInFlight: 1,
      );
    }
  } finally {
    hud?.dispose();
    layer?.dispose();
    backend.host.releaseTexture(backdrop);
    city.dispose();
  }
}
