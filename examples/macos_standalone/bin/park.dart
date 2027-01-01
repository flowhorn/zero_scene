import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:scene_metal/scene_metal.dart';
import 'package:scene_metal/vegetation.dart';
import 'package:scene_vegetation/scene_vegetation.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zero_scene_gpu/gpu_backend.dart' as gpu;

import 'downtown.dart';
import 'downtown_stats.dart';
import 'park_dash.dart';
import 'park_grass.dart';
import 'park_puppy.dart';
import 'park_puppy_rig.dart';
import 'park_skin.dart';
import 'park_sound.dart';
import 'scene_sound.dart';

// An illustrative riverside lawn opposite Lower Manhattan, above the waves.
// Use a local frame for the grass so its millimetre-wide tips stay stable.
final _lawn = Vector3(320, 4.2, 1320);

({MeshletCamera city, Float32List lawn}) parkCamera(
  double seconds, {
  bool puppy = true,
}) {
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
  final lawn = Float32List(48)
    ..setAll(0, vp.storage)
    ..setAll(16, eye.storage)
    ..[19] = seconds % flightSeconds;
  if (puppy) writePuppyPose(lawn, seconds);
  return (city: city, lawn: lawn);
}

Future<MetalStrandLayer> meadow(
  MetalBackend backend,
  int width,
  int height, {
  ParkPuppy? puppy,
  ParkDash? dash,
}) async {
  // Both animals use the preparation pass and the grass shadow.
  if (dash != null) puppy = null;
  Future<String> shader(String name) async => utf8.decode(
    Uint8List.sublistView(await backend.assets.load('assets/$name.metal')),
  );
  final source = StringBuffer();
  if (puppy != null || dash != null) source.writeln('#define PARK_ANIMAL 1');
  if (dash != null) source.writeln('#define PARK_DASH 1');
  source.writeln('#include <metal_stdlib>\nusing namespace metal;');
  source.writeln('constant float parkDuration = $flightSeconds.;');
  source.writeln(meadowSource(MeadowWind()));
  source.writeln(branchingTreeSource(spreadingElm));
  source.writeln(await shader('park'));
  source.writeln(parkGrassShader);
  final groom = puppy?.groom;
  if (puppy != null && groom != null) {
    final puppyCoat = groom.profile;
    source.writeln(puppy.shaderConstants);
    source.writeln('constant uint whiskerOffset = ${groom.count}u;');
    source.writeln('constant StrandField coat = ${strandField(puppyCoat)};');
    source.writeln(await shader('puppy'));
  }
  if (dash != null) {
    source.writeln(parkGroundShader);
    source.writeln('constant uint dashVertices = ${dash.vertexCount}u;');
    source.writeln(await shader('dash'));
  }
  return MetalStrandLayer(
    backend,
    width,
    height,
    source: source.toString(),
    material: dash?.colors,
    preparation: dash != null
        ? (
            kernel: 'skinDash',
            count: dash.vertexCount,
            stride: 32,
            bindings: dash.bindings(),
          )
        : puppy == null
        ? null
        : (
            kernel: 'skinPuppy',
            count: puppy.vertexCount,
            stride: 64,
            bindings: puppy.bindings(),
          ),
    batches: [
      for (final entry in parkGrass.entries)
        (
          vertex: entry.key,
          vertices: entry.value.verticesPerStrip,
          count: entry.value.count,
        ),
      // Each of the 24 curves has 20 rings of quads. The final 16
      // split four ways three times, with 32 leaves per terminal shoot.
      (
        vertex: 'branches',
        vertices: spreadingElm.ringVertices,
        count: spreadingElm.limbStrips,
      ),
      (vertex: 'twigs', vertices: 8, count: spreadingElm.twigCount),
      (vertex: 'leaves', vertices: 8, count: spreadingElm.leafCount),
      (vertex: 'fallingLeaves', vertices: 14, count: 64),
      (vertex: 'flowers', vertices: 10, count: 720 * 16),
      if (dash != null) ...[
        (vertex: 'soil', vertices: 2 * 129, count: 112),
        (vertex: 'dashSkin', vertices: 3, count: dash.triangleCount),
      ],
      if (puppy != null && groom != null) ...[
        (vertex: 'puppySkin', vertices: 3, count: puppy.triangleCount),
        (vertex: 'puppyDetails', vertices: 66, count: 10 * 24),
        (vertex: 'puppyWhisker', vertices: 10, count: whiskerCount),
        (
          vertex: 'puppyFur',
          vertices: groom.profile.verticesPerStrip,
          count: groom.count,
        ),
      ],
    ],
  );
}

Future<void> runPark(MetalBackend backend, List<String> args) async {
  final withDash = args.contains('--dash');
  final puppy = !withDash && !args.contains('--no-puppy');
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
  SceneSound? sound;
  try {
    final dash = withDash ? await ParkDash.load(backend) : null;
    final dog = puppy ? await ParkPuppy.load(backend) : null;
    final grass = layer = await meadow(
      backend,
      width,
      height,
      puppy: dog,
      dash: dash,
    );
    await city.warmUp(backdrop, parkCamera(start, puppy: puppy).city);
    sound = await SceneSound.open(args, parkSound(puppy: puppy, dash: dash));
    Future<void> draw(gpu.Texture color, Duration elapsed) async {
      final seconds = start + elapsed.inMicroseconds / 1e6;
      sound?.advance(seconds);
      final camera = parkCamera(seconds, puppy: puppy);
      dash?.advance(seconds);
      final constants =
          dash?.constants(camera.lawn) ??
          dog?.constants(camera.lawn) ??
          camera.lawn;
      Future<void> drawCity() => city.renderer.draw(backdrop, camera.city);
      Future<void> drawPark() =>
          grass.draw(color, backdrop, constants, overlay: hud?.texture);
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
    await sound?.close();
    hud?.dispose();
    layer?.dispose();
    backend.host.releaseTexture(backdrop);
    city.dispose();
  }
}
