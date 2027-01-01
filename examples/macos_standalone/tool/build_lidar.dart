// Offline conversion of NOAA Digital Coast 9306 and NYC 2017 land cover.
// See assets/SOURCES.md for the exact LAS tiles and raster crop.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:scene_formats/point_cloud.dart';

const tiles = [
  977192,
  977195,
  977197,
  977200,
  980192,
  980195,
  980197,
  980200,
  980202,
  982192,
  982195,
  982197,
  982200,
  982202,
];
const w = 1025, h = 769;
final ground = Float64List(w * h), hits = Uint32List(w * h);
final top = Float32List(2048 * 1536);
int returns = 0, groundCount = 0, canopyCount = 0;

// Linearize EPSG:6347 -> EPSG:2263 at the CityGML origin, using PROJ
// coordinates at the origin and 1000 US survey feet along each axis.
// The two projections differ by less than a centimetre from this local
// approximation over the crop. Both horizontal axes below are metres.
(double, double) local(double east, double north) {
  final u = east - 583352.6466784091, v = north - 4507366.360675876;
  const a = 304.6857869177, b = 3.469081407;
  const scale = 304.80061 / (a * a + b * b);
  final e = (a * u + b * v) * scale, n = (a * v - b * u) * scale;
  return (-.958 * n - .287 * e, .287 * n - .958 * e);
}

Uint8List coverGrid(Uint8List source) {
  if (source.length != 18000 * 18000) {
    throw const FormatException('Expected 18000 square byte crop');
  }
  final out = Uint8List(4096 * 3072);
  const factor = 2 / (.30480061 * (.958 * .958 + .287 * .287));
  for (int j = 0; j < 3072; j++) {
    final z = j * .5 - 1023.75;
    for (int i = 0; i < 4096; i++) {
      final x = i * .5 - 1023.75;
      final col =
          (2 * (980596.1513 - 976096.93) + factor * (-.287 * x - .958 * z))
              .floor();
      final row =
          (2 * (203542.30 - 199041.9044) + factor * (.958 * x - .287 * z))
              .floor();
      out[j * 4096 + i] = source[row * 18000 + col];
    }
  }
  return out;
}

void accumulate(File file, Uint8List cover) {
  final input = file.openSync();
  try {
    final header = input.readSync(375);
    if (header.length != 375 || String.fromCharCodes(header, 0, 4) != 'LASF') {
      throw FormatException('Missing LAS header in $file');
    }
    final info = ByteData.sublistView(header);
    if (header[25] != 4 ||
        header[104] != 6 ||
        info.getUint16(105, Endian.little) != 30) {
      throw const FormatException(
        'Decompress the LAS 1.4 format 6 tiles first',
      );
    }
    final start = info.getUint32(96, Endian.little),
        count = info.getUint64(247, Endian.little);
    if (start < 375 || count == 0 || start + count * 30 > input.lengthSync()) {
      throw FormatException('Truncated $file');
    }
    // Keep Scene's double-precision recentering without holding a city
    // tile in memory. An unfiltered LAS block preserves the class byte's
    // one-to-one relationship with the decoded positions.
    const batch = 200000;
    final bytes = Uint8List(375 + 30 * batch)..setAll(0, header);
    final view = ByteData.sublistView(bytes)
      ..setUint32(96, 375, Endian.little)
      ..setUint32(100, 0, Endian.little);
    input.setPositionSync(start);
    for (int at = 0; at < count; at += batch) {
      final n = math.min(batch, count - at);
      view.setUint64(247, n, Endian.little);
      if (input.readIntoSync(bytes, 375, 375 + 30 * n) != 30 * n) {
        throw const FormatException('Short LAS block');
      }
      final cloud = readLasPointCloud(bytes);
      final pos = cloud.positions;
      for (int i = 0; i < n; i++) {
        final c = bytes[375 + 30 * i + 16];
        if (c != 2 && c != 1) continue;
        final (x, z) = local(
          pos[i * 3] + cloud.originX,
          pos[i * 3 + 1] + cloud.originY,
        );
        if (x < -1024 || x >= 1024 || z < -1024 || z >= 512) continue;
        final y = pos[i * 3 + 2] + cloud.originZ;
        if (c == 2 && y >= -1 && y < 40) {
          final k = ((z + 1024) * .5).round() * w + ((x + 1024) * .5).round();
          hits[k]++;
          ground[k] += y;
          groundCount++;
        } else if (c == 1 &&
            y > 2 &&
            y < 58 &&
            cover[((z + 1024) * 2).floor() * 4096 + ((x + 1024) * 2).floor()] ==
                1) {
          final k = (z.floor() + 1024) * 2048 + x.floor() + 1024;
          if (y > top[k]) top[k] = y;
          canopyCount++;
        }
      }
    }
    returns += count;
    print('$file: $count');
  } finally {
    input.closeSync();
  }
}

// Seed empty cells from the closest occupied cell. Smooth gaps under
// buildings while keeping surveyed terrain anchored.
Uint16List terrain() {
  final queue = Uint32List(w * h);
  int size = 0;
  final seen = Uint8List(w * h);
  for (int i = 0; i < hits.length; i++) {
    if (hits[i] == 0) continue;
    ground[i] /= hits[i];
    seen[i] = 1;
    queue[size++] = i;
  }
  if (size == 0) throw StateError('No classified ground');
  print('$size direct terrain cells');
  for (int j = 0; j < size; j++) {
    final i = queue[j];
    for (final d in const [-1, 1, -w, w]) {
      final k = i + d;
      if (k < 0 ||
          k >= seen.length ||
          seen[k] != 0 ||
          d == -1 && i % w == 0 ||
          d == 1 && k % w == 0) {
        continue;
      }
      ground[k] = ground[i];
      seen[k] = 1;
      queue[size++] = k;
    }
  }
  for (int j = 0; j < 14; j++) {
    for (int z = 1; z < h - 1; z++) {
      for (int x = 1; x < w - 1; x++) {
        final i = z * w + x;
        if (j > 0 && hits[i] != 0) continue;
        final avg =
            (ground[i + 1] + ground[i - 1] + ground[i + w] + ground[i - w]) *
            .25;
        ground[i] = .5 * (ground[i] + avg);
      }
    }
  }
  return Uint16List.fromList([
    for (final v in ground) (100 * v).round().clamp(0, 4000),
  ]);
}

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected LAS directory and NYC land cover crop');
  }
  final cover = coverGrid(File(args[1]).readAsBytesSync());
  final root = Directory('assets/downtown')..createSync(recursive: true);
  void save(String name, TypedData data) => File(
    '${root.path}/$name.bin.gz',
  ).writeAsBytesSync(gzip.encode(Uint8List.sublistView(data)));
  save('cover', cover);
  for (final id in tiles) {
    accumulate(File('${args[0]}/$id.las'), cover);
  }
  final elevations = terrain();
  save('elevation', elevations);
  final crowns = Uint8List(top.length);
  for (int i = 0; i < top.length; i++) {
    if (top[i] <= 0) continue;
    final y = ground[(i ~/ 4096) * w + (i % 2048) ~/ 2];
    final height = top[i] - y;
    if (height >= 3 && height <= 32) crowns[i] = (height * 5).round();
  }
  save('crowns', crowns);
  print(
    '$returns returns, $groundCount ground, $canopyCount canopy candidates',
  );
}
