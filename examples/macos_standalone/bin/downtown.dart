import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:scene_metal/scene_metal.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zero_scene_gpu/gpu_backend.dart' as gpu;

import 'downtown_material.dart';
import 'downtown_stats.dart';
import 'meshlet_city.dart' show decodeSky;
import 'traffic.dart';

const riverSeconds = 8;
const flightSeconds = riverSeconds + 24;
const downtownWidth = 1920, downtownHeight = 1080;

// Metres south, above sea level, west. The extra controls at each end
// continue the camera's velocity through the first and last shot.
final _route = [
  Vector3(957, 238, -679),
  Vector3(850, 204, -630),
  Vector3(760, 178, -600),
  Vector3(680, 150, -566),
  Vector3(600, 148, -554),
  Vector3(520, 122, -545),
  Vector3(476, 128, -498),
  Vector3(446, 122, -444),
  Vector3(379, 89, -442),
  Vector3(358, 47, -365),
  Vector3(340, 28, -290),
  Vector3(304, 32, -236),
  Vector3(219, 55, -254),
  Vector3(125, 78, -259),
  Vector3(82, 116, -204),
  Vector3(75, 162, -125),
  Vector3(59, 195, -44),
  Vector3(49, 222, 42),
  Vector3(-3, 252, 100),
  Vector3(-58, 270, 173),
  Vector3(-150, 280, 182),
];

Vector3 _position(double t) {
  final i = t.floor() + 1;
  final a = _route[i - 1], b = _route[i], c = _route[i + 1], d = _route[i + 2];
  final f = t - t.floor();
  return b +
      ((c - a) +
              ((a * 2 - b * 5 + c * 4 - d) + (b * 3 - a - c * 3 + d) * f) * f) *
          (f * .5);
}

MeshletCamera downtownCamera(double seconds) {
  final time = seconds % flightSeconds;
  if (time < riverSeconds) {
    final u = time / riverSeconds;
    // Let the swell pass under the lens before accelerating into the climb.
    final travel = u * (.035 + .965 * u * u);
    final eye = Vector3(
      696 - 407 * travel,
      4.2 + 96 * u * u * u,
      1280 - 618 * travel,
    );
    final target = Vector3(222 - 175 * travel, 6 + 161 * u * u, -40);
    final vp = makePerspectiveMatrix(.79, 16 / 9, .7, 4500)
      ..multiply(makeViewMatrix(eye, target, Vector3(0, 1, 0)));
    return MeshletCamera(
      viewProjection: vp,
      eye: eye,
      seconds: time - riverSeconds,
    );
  }
  final t = (time - riverSeconds) / 1.5;
  final eye = _position(t);
  // Blend near and far targets to anticipate the narrow turns. Pan back
  // toward the skyline while passing the World Trade Center.
  final look = (_position(t + .55) + _position(t + 1.6)) * .5 - eye;
  final pan = ((t - 14.4) / 1.6).clamp(0.0, 1.0);
  final blend = pan * pan * (3 - 2 * pan);
  look.x += (-90 - look.x) * blend;
  look.z += (-27 - look.z) * blend;
  final tangent = (_position(t + .1) - eye).normalized();
  final turn = tangent.cross(look.normalized()).y;
  look.y = look.y * .45 - 9 + blend * 6;
  final up =
      Vector3(0, 1, 0) + Vector3(-tangent.z, 0, tangent.x) * (turn * .15);
  final vp = makePerspectiveMatrix(
    .98,
    downtownWidth / downtownHeight,
    .7,
    4500,
  )..multiply(makeViewMatrix(eye, eye + look, up));
  return MeshletCamera(
    viewProjection: vp,
    eye: eye,
    seconds: time - riverSeconds,
  );
}

class Downtown {
  Downtown._(this.backend, this.textures, this.renderer);
  final MetalBackend backend;
  final List<gpu.Texture> textures;
  final MetalMeshletRenderer renderer;

  static Future<Downtown> load(
    MetalBackend backend, {
    int width = downtownWidth,
    int height = downtownHeight,
  }) async {
    if (width * 9 != height * 16) {
      throw ArgumentError('The flight camera requires a 16:9 target');
    }
    final assets = backend.assets;
    Future<Uint8List> inflate(String name) async => Uint8List.fromList(
      gzip.decode(Uint8List.sublistView(await assets.load('assets/$name.gz'))),
    );
    final index =
        jsonDecode(
              utf8.decode(
                Uint8List.sublistView(
                  await assets.load('assets/downtown/index.json'),
                ),
              ),
            )
            as Map<String, dynamic>;
    final pages = MetalMeshletPages(
      bounds: Float32List.sublistView(await inflate('downtown/bounds.bin')),
      base: await inflate('downtown/base.bin'),
      pageSizes: [for (final tile in index['tiles'] as List) tile[3] as int],
      readPage: (id) => inflate('downtown/$id.bin'),
      triangles: index['batch'] as int,
    );
    final ctx = backend.context;
    final sky =
        ctx.createTexture(
          .devicePrivate,
          2048,
          1024,
          enableRenderTargetUsage: false,
        )..overwrite(
          ByteData.sublistView(
            decodeSky(
              await assets.load('assets/kloppenheim_06_puresky_2k.hdr'),
            ),
          ),
        );
    final roofs = ctx.createTexture(
      .devicePrivate,
      2048,
      2048,
      format: .r8UNormInt,
      enableRenderTargetUsage: false,
    )..overwrite(ByteData.sublistView(await inflate('downtown/roofs.bin')));
    final facades = ctx.createTexture(
      .devicePrivate,
      512,
      512,
      textureType: .texture2DArray,
      layerCount: 5,
      mipLevelCount: 10,
      enableRenderTargetUsage: false,
    );
    final pixels = await inflate('facades.rgba');
    int offset = 0;
    for (int i = 0; i < 5; i++) {
      for (int mip = 0; mip < 10; mip++) {
        final size = 512 >> mip;
        final end = offset + size * size * 4;
        facades.overwrite(
          ByteData.sublistView(pixels, offset, end),
          slice: i,
          mipLevel: mip,
        );
        offset = end;
      }
    }
    final walls = ctx.createTexture(
      .devicePrivate,
      2048,
      2048,
      enableRenderTargetUsage: false,
    )..overwrite(ByteData.sublistView(await inflate('downtown/surfaces.bin')));
    final ground = ctx.createTexture(
      .devicePrivate,
      4096,
      4096,
      enableRenderTargetUsage: false,
    )..overwrite(ByteData.sublistView(await inflate('downtown/ground.bin')));
    final segments = ctx.createTexture(
      .devicePrivate,
      128,
      128,
      format: .r32g32b32a32Float,
      enableRenderTargetUsage: false,
    )..overwrite(ByteData.sublistView(await inflate('downtown/segments.bin')));
    final light = ctx.createTexture(
      .devicePrivate,
      2048,
      2048,
      format: .r8UNormInt,
      enableRenderTargetUsage: false,
    )..overwrite(ByteData.sublistView(await inflate('downtown/light.bin')));
    final textures = [sky, roofs, facades, walls, ground, segments, light];
    final renderer = MetalMeshletRenderer(
      backend,
      pages.scene,
      width: width,
      height: height,
      pages: pages,
      pageVertexSource: trafficSource,
      surfaceVertices: waterVertices,
      planarReflection: true,
      materialSource: downtownMaterial,
      materialTextures: textures,
    );
    return Downtown._(backend, textures, renderer);
  }

  Future<void> warmUp(gpu.Texture color, MeshletCamera camera) async {
    await renderer.draw(color, camera);
    await renderer.waitForPages();
    await renderer.draw(color, camera);
  }

  void dispose() {
    renderer.dispose();
    for (final texture in textures) {
      backend.host.releaseTexture(texture);
    }
  }
}

Future<void> runDowntown(MetalBackend backend, List<String> args) async {
  final uhd = args.contains('--4k');
  final width = uhd ? 3840 : downtownWidth,
      height = uhd ? 2160 : downtownHeight;
  final city = await Downtown.load(backend, width: width, height: height);
  final renderer = city.renderer;
  String? option(String key) =>
      args.where((a) => a.startsWith('--$key=')).firstOrNull?.split('=').last;
  final start = double.parse(option('time') ?? '0');
  final profile = option('profile');
  final stats = DisplayStats();
  final hud = args.contains('--stats')
      ? FlightOverlay(backend, width, height)
      : null;
  const warm = Duration(seconds: 2);
  final measured = profile != null;
  try {
    if (args.contains('--headless')) {
      final color = backend.context.createTexture(
        .devicePrivate,
        width,
        height,
      );
      try {
        final camera = downtownCamera(start);
        await city.warmUp(color, camera);
        await renderer.draw(color, camera);
        final bytes = await backend.readTextureAsync(color);
        final image = img.Image.fromBytes(
          width: width,
          height: height,
          bytes: bytes.buffer,
          numChannels: 4,
        );
        final file = File('.dart_tool/downtown.png');
        await file.writeAsBytes(img.encodePng(image));
        print('Rendered ${file.path}');
      } finally {
        backend.host.releaseTexture(color);
      }
    } else {
      await runMetalWindow(
        backend: backend,
        title: 'Lower Manhattan',
        width: width,
        height: height,
        frameLimit: int.tryParse(option('frames') ?? ''),
        durationLimit: measured
            ? warm + const Duration(seconds: flightSeconds)
            : null,
        onPresented: hud != null || measured ? stats.presented : null,
        draw: (color, elapsed) async {
          final time = measured
              ? ((elapsed - warm).inMicroseconds / 1e6).clamp(
                  0.0,
                  flightSeconds - .00001,
                )
              : start + elapsed.inMicroseconds / 1e6;
          final camera = downtownCamera(time);
          if (hud == null && !measured) return renderer.draw(color, camera);
          hud?.update(stats.snapshots);
          final tiles = renderer.residentPages;
          final task = backend.timeGpuWork(
            () => renderer.draw(color, camera, overlay: hud?.texture),
          );
          await task.result;
          stats.complete(elapsed, task.timing.elapsed, tiles);
        },
      );
      if (profile != null) {
        print(
          'Drawable timestamps: ${stats.frames.length} valid, ${stats.dropped} missing.',
        );
        stats.save(
          profile,
          backend.deviceName,
          width,
          height,
          warm.inMicroseconds,
          warm.inMicroseconds + riverSeconds * 1000000,
          warm.inMicroseconds + flightSeconds * 1000000,
        );
      }
    }
    print(
      '${renderer.residentPages} tiles resident, ${renderer.pageUploads} uploads, ${renderer.pageEvictions} evictions',
    );
  } finally {
    hud?.dispose();
    city.dispose();
  }
}
