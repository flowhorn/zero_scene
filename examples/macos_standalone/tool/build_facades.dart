// GPU texture bake. See assets/SOURCES.md for photographer credits and licenses.
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

// Upper left, upper right, lower right, lower left on the oriented photograph.
const panels = <String, List<double>>{
  'wtc': [.64, .455, .975, .461, .982, .955, .416, .937],
  'stone': [.189, .289, .645, .289, .646, .827, .189, .827],
  'brick': [.174, .243, .687, .391, .685, .79, .146, .69],
  'apts': [.056, .027, .497, .027, .494, .878, .055, .878],
  'glass': [.575, .225, .708, .319, .706, .512, .571, .56],
};

void main(List<String> args) {
  final packed = BytesBuilder(copy: false);
  for (final entry in panels.entries) {
    final source = img.bakeOrientation(
      img.decodeJpg(File('${args.single}/${entry.key}.jpg').readAsBytesSync())!,
    );
    final p = entry.value;
    final dx = p[0] - p[2] + p[4] - p[6], dy = p[1] - p[3] + p[5] - p[7];
    final det = (p[2] - p[4]) * (p[7] - p[5]) - (p[6] - p[4]) * (p[3] - p[5]);
    final g = (dx * (p[7] - p[5]) - dy * (p[6] - p[4])) / det;
    final h = ((p[2] - p[4]) * dy - (p[3] - p[5]) * dx) / det;
    var level = img.Image(width: 512, height: 512, numChannels: 4);
    for (final pixel in level) {
      final u = (pixel.x + .5) / 512, v = (pixel.y + .5) / 512;
      double uv(int i) =>
          (p[i] * (1 - u - v) +
              p[i + 2] * (1 + g) * u +
              p[i + 6] * (1 + h) * v) /
          (1 + g * u + h * v);
      final sample = source.getPixelInterpolate(
        uv(0) * source.width,
        uv(1) * source.height,
      );
      pixel.setRgba(sample.r, sample.g, sample.b, 255);
    }
    while (true) {
      packed.add(level.getBytes());
      if (level.width == 1) break;
      level = img.copyResize(
        level,
        width: level.width ~/ 2,
        height: level.height ~/ 2,
        interpolation: img.Interpolation.average,
      );
    }
    print('Packed ${entry.key} from ${source.width} × ${source.height}');
  }
  File(
    'assets/facades.rgba.gz',
  ).writeAsBytesSync(gzip.encode(packed.takeBytes()));
}
