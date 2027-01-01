import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:scene_metal/scene_metal.dart';
import 'package:vector_math/vector_math.dart';
import 'package:zero_scene_gpu/gpu_backend.dart' as gpu;
import 'package:zero_scene_renderer/zero_scene_renderer.dart';

import 'waterfront.dart';
export 'waterfront.dart' show cityMaterial;

/// Each vertical band contains all eight faces, keeping its bounds conservative
/// under taper and chamfer. The final cluster is the roof.
MeshletGeometry tower({bool whole = false}) {
  final xyz = <double>[], indices = <int>[];
  const outline = [
    (-1.0, -.8),
    (-.8, -1.0),
    (.8, -1.0),
    (1.0, -.8),
    (1.0, .8),
    (.8, 1.0),
    (-.8, 1.0),
    (-1.0, .8),
  ];
  for (var band = 0; band < 3; band++) {
    for (var i = 0; i < 8; i++) {
      final a = xyz.length ~/ 3;
      for (final y in [band / 3, (band + 1) / 3]) {
        for (final (x, z) in [outline[i], outline[(i + 1) % 8]]) {
          xyz.addAll([x, y, z]);
        }
      }
      indices.addAll([a, a + 2, a + 1, a + 1, a + 2, a + 3]);
    }
  }
  final roof = xyz.length ~/ 3;
  for (final (i, (x, z)) in outline.indexed) {
    xyz.addAll([x, 1, z]);
    indices.addAll([roof + 8, roof + (i + 1) % 8, roof + i]);
  }
  xyz.addAll([0, 1, 0]);
  return MeshletGeometry(
    positions: Float32List.fromList(xyz),
    indices: Uint32List.fromList(indices),
    maxTriangles: whole ? 56 : 16,
    maxVertices: whole ? 105 : 32,
  );
}

/// Decode the bundled Radiance scanlines into a square-root encoded linear
/// radiance map. The logarithmic exponent is expanded before filtering.
Uint8List decodeSky(ByteData bytes) {
  final src = Uint8List.sublistView(bytes);
  const marker = '-Y 1024 +X 2048\n';
  final end = ascii
      .decode(src.sublist(0, 128), allowInvalid: true)
      .indexOf(marker);
  if (end < 0) throw const FormatException('Unexpected Radiance dimensions');
  var p = end + marker.length;
  final out = Uint8List(2048 * 1024 * 4);
  final table = Uint8List.fromList(
    List.generate(
      65536,
      (i) => (255 * math.sqrt((i % 256) * math.pow(2.0, (i >> 8) - 136) / 6))
          .clamp(0, 255)
          .round(),
    ),
  );
  for (var y = 0; y < 1024; y++) {
    if (bytes.getUint32(p) != 0x02020800) {
      throw const FormatException('Unexpected RGBE scanline');
    }
    p += 4;
    final start = y * 2048 * 4;
    for (var channel = 0; channel < 4; channel++) {
      for (var x = 0; x < 2048;) {
        final n = src[p++], size = n > 128 ? n - 128 : n;
        if (size == 0 || x + size > 2048) {
          throw const FormatException('Invalid scanline run');
        }
        final value = n > 128 ? src[p++] : null;
        for (var i = 0; i < size; i++) {
          out[start + 4 * (x++) + channel] = value ?? src[p++];
        }
      }
    }
    for (var i = start; i < start + 8192; i += 4) {
      final base = out[i + 3] << 8;
      for (var j = 0; j < 3; j++) {
        out[i + j] = table[base + out[i + j]];
      }
      out[i + 3] = 255;
    }
  }
  return out;
}

final class Manhattan {
  Manhattan._(this.backend, this.footprints, this.textures);
  final MetalBackend backend;
  final List<List<int>> footprints;
  final List<gpu.Texture> textures;

  static Future<Manhattan> load(MetalBackend backend) async {
    final entries =
        jsonDecode(await backend.assets.loadString('assets/manhattan.json'))
            as List;
    final rows = [for (final entry in entries) List<int>.from(entry)];
    final sky = decodeSky(
      await backend.assets.load('assets/kloppenheim_06_puresky_2k.hdr'),
    );
    // Two metres per texel. Rays sample the roof field for sun visibility
    // and nearby structures reflected in glass.
    final heights = Uint8List(2048 * 2048);
    for (final r in rows) {
      final x = r[2] / 20 + 1024, z = r[3] / 20 + 1024;
      final w = r[4] / 40, d = r[5] / 40;
      final c = math.cos(r[7] / 10000), s = math.sin(r[7] / 10000);
      final radius = (w + d).ceil();
      for (var j = z.floor() - radius; j <= z.ceil() + radius; j++) {
        if (j < 0 || j >= 2048) continue;
        for (var i = x.floor() - radius; i <= x.ceil() + radius; i++) {
          if (i < 0 || i >= 2048) continue;
          final dx = i + .5 - x, dz = j + .5 - z;
          if ((dx * c + dz * s).abs() > w || (dz * c - dx * s).abs() > d) {
            continue;
          }
          final at = j * 2048 + i;
          heights[at] = math.max(heights[at], (r[6] / 20).round());
        }
      }
    }
    gpu.Texture upload(Uint8List data, int h, gpu.PixelFormat format) {
      return backend.context.createTexture(
        .devicePrivate,
        2048,
        h,
        format: format,
        enableRenderTargetUsage: false,
      )..overwrite(ByteData.sublistView(data));
    }

    return Manhattan._(backend, rows, [
      upload(sky, 1024, .r8g8b8a8UNormInt),
      upload(heights, 2048, .r8UNormInt),
    ]);
  }

  void dispose() => textures.forEach(backend.host.releaseTexture);

  MeshletScene district({bool whole = false, bool stress = false}) {
    final random = math.Random(790);
    final data = <double>[], details = <double>[];
    double rand(double lo, double hi) => lo + (hi - lo) * random.nextDouble();
    void block(
      double x,
      double z,
      double y,
      double w,
      double d,
      double h,
      int type, {
      double yaw = 0,
      double bevel = .012,
      double? crown,
      double taper = 1,
    }) {
      if (d > w) {
        final tmp = d;
        d = w;
        w = tmp;
        yaw += math.pi / 2;
      }
      data.addAll([x, y, z, w / 2, h, yaw, type.toDouble(), 0]);
      details.addAll([d / w, bevel, crown ?? bevel, taper]);
    }

    for (final r in footprints) {
      final id = r[0],
          year = r[1],
          x = r[2] / 10,
          z = r[3] / 10,
          w = r[4] / 10,
          d = r[5] / 10,
          h = r[6] / 10,
          yaw = r[7] / 10000;
      void section(
        double y,
        double height,
        double scale,
        int material, {
        double taper = 1,
        double cut = .015,
        double? top,
      }) {
        block(
          x,
          z,
          y,
          w * scale,
          d * scale,
          height,
          material,
          yaw: yaw,
          bevel: cut,
          crown: top,
          taper: taper,
        );
      }

      if (id == 1088469) {
        // One World Trade Center. Eight triangular facets over a square base.
        section(0, 56, 1, 1);
        section(56, h - 56, 1, 0, cut: .003, top: .997);
        section(h, 3, .68, 7, cut: .995);
        for (final level in [4.0, 9.0, 14.0]) {
          section(h + level, 1.3, .52, 7, cut: .55);
        }
        for (var i = 0; i < 5; i++) {
          section(h + i * 22, 22, .079 - i * .014, 7, cut: .55);
        }
        continue;
      }
      final modern = year >= 1999 && h > 95;
      final deco = year < 1942 && year > 0 && h > 84;
      final kind = modern
          ? random.nextInt(3)
          : year >= 1950 && h > 110
          ? 1 + random.nextInt(3)
          : 4 + random.nextInt(3);
      if (id == 1000059 || id == 1000060 || id == 1000058 || id == 1000057) {
        section(0, 30, 1, 5);
        section(30, h - 59, .7, 12);
        section(h - 29, 3, .714, 7);
        section(h - 26, 6, .665, 12);
        section(h - 20, 1, .69, 7);
        if (id == 1000060) {
          for (var band = 0; band < 7; band++) {
            final start = math.sqrt(1 - math.pow(band / 7, 2));
            final end = math.sqrt(1 - math.pow((band + 1) / 7, 2));
            section(
              h - 19 + band * 19 / 7,
              19 / 7,
              .56 * start,
              13,
              cut: .58,
              taper: math.max(.02, end / start),
            );
          }
        } else {
          section(
            h - 19,
            19,
            .66,
            13,
            cut: .03,
            taper: id == 1000057 ? .67 : .04,
          );
        }
        continue;
      } else if (deco) {
        section(0, h * .36, 1, kind);
        section(h * .36, h * .33, .79, kind);
        section(h * .69, h * .24, .59, kind);
        section(h * .93, h * .07, .45, 7, taper: .25);
        continue;
      } else if (h > 60) {
        final base = math.min(h * .28, 24.0);
        section(0, base, 1, kind);
        section(
          base,
          h - base,
          modern ? .94 : .84,
          kind,
          cut: modern && id % 7 == 0 ? .46 : .016,
        );
      } else {
        section(0, h, 1, kind);
      }
      if (h > 110 && modern) {
        section(h - 1.6, 1.9, .95, 7);
        section(h, 4, .86, kind);
      }
      if (h > 20) {
        final roofHeight = rand(1.2, 5.6);
        section(h, roofHeight, .31, 7);
        if (h > 95 && id % 3 == 0) {
          block(x, z, h + roofHeight, .65, .65, rand(6, 23), 7);
        }
      }
      if (stress) {
        for (var j = 0; j < 12; j++) {
          block(
            x + rand(-.24, .24) * w,
            z + rand(-.24, .24) * d,
            h,
            1.6,
            1.7,
            rand(1.5, 4.0),
            7,
          );
        }
      }
    }
    // Approximate Battery Park City's esplanade with a recessed yacht basin.
    for (var i = -33; i <= 26; i++) {
      final x = i * 44.0;
      final coast = x < -680
          ? 268.0
          : x < 0
          ? 419.0
          : x < 215
          ? 238.0
          : x < 551
          ? 363.0
          : 363 - (x - 551) * .27;
      block(x, coast - 620, -4, 44, 1240, 7, 9, bevel: 0);
      for (var j = 0; j < 10; j++) {
        final tx = x + rand(-22, 22),
            tz = coast - rand(6, 29),
            size = rand(6, 14);
        block(tx, tz, 3, 1, 1, 5, 9);
        block(
          tx,
          tz,
          5,
          size,
          size,
          rand(6, 15),
          11,
          bevel: .6,
          taper: rand(.24, .76),
        );
      }
      if (i % 10 == 0) block(x, coast + 31, -2, 18, 70, 4, 9);
    }
    // Marina pontoons, sailboat hulls, cabins, spars and mooring piles.
    for (var j = 0; j < 3; j++) {
      final z = 272.0 + j * 44;
      block(99, z, .05, 146, 3, 1, 9);
      for (var i = 0; i < 13; i++) {
        final x = 35.0 + i * 10;
        if (random.nextDouble() < .19) continue;
        final length = rand(11, 24);
        final center = z + 2 + length * .5;
        block(x, center, -1, 5, length, 2.7, 14, bevel: .36);
        block(x, center, 1.7, 4.2, length * .6, 1.3, 2, bevel: .22);
        block(x, center, 3, 4.4, length * .6, .42, 14);
        if (i % 3 != 0) {
          block(x, center, 3.4, .28, .28, length * 1.35, 14);
          block(x, center + 2, 5, .24, 7, .24, 14);
        }
      }
    }
    return MeshletScene(
      geometry: tower(whole: whole),
      instances: Float32List.fromList(data),
      attributes: Float32List.fromList(details),
      materials: Float32List.fromList(waterfrontMaterials),
    );
  }
}

MeshletCamera flight(int width, int height, double seconds) {
  final t = seconds * math.pi / 64;
  final eye = Vector3(
    690 + 548 * math.sin(t),
    46 + 62 * (1 - math.cos(t)),
    1550 - 136 * math.sin(t),
  );
  final target = Vector3(285 + 105 * math.sin(t), 156, 0);
  final vp = makePerspectiveMatrix(.532, width / height, 1, 5450)
    ..multiply(makeViewMatrix(eye, target, Vector3(0, 1, 0)));
  return MeshletCamera(viewProjection: vp, eye: eye, seconds: seconds);
}
