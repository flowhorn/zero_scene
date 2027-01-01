// Maintainer tool. Use a saved NYC Open Data response as the optional argument.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

Future<void> main(List<String> args) async {
  final uri = Uri.https('data.cityofnewyork.us', '/resource/5zhs-2jue.json', {
    r'$select': 'the_geom,height_roof,bin,construction_year',
    r'$where':
        'within_box(the_geom,40.728,-74.021,40.698,-73.994) AND height_roof > 19',
    r'$limit': '25000',
    r'$order': 'height_roof DESC',
  });
  final client = HttpClient();
  final String source;
  try {
    if (args.isNotEmpty) {
      source = await File(args.single).readAsString();
    } else {
      final response = await (await client.getUrl(uri)).close();
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      source = await response.transform(utf8.decoder).join();
    }
  } finally {
    client.close();
  }
  final output = <List<int>>[];
  // Local east/north tangent plane rotated to face the Hudson. Use the
  // longest wall for orientation and fit a rectangle to each outer ring.
  for (final row in jsonDecode(source) as List) {
    final h = double.parse(row['height_roof']) * .3048;
    for (final polygon in row['the_geom']['coordinates'] as List) {
      final points = <math.Point<double>>[];
      var longest = 0.0, angle = 0.0;
      for (final xy in polygon.first as List) {
        final east = ((xy[0] as num) + 74.01318) * 84503.0;
        final north = ((xy[1] as num) - 40.713) * 111055.0;
        final p = math.Point<double>(
          -.958 * north - .287 * east,
          .287 * north - .958 * east,
        );
        if (points.isNotEmpty) {
          final v = p - points.last;
          if (v.magnitude > longest) {
            longest = v.magnitude;
            angle = math.atan2(v.y, v.x);
          }
        }
        points.add(p);
      }
      if (longest < 3) continue;
      final c = math.cos(angle), s = math.sin(angle);
      final u = points.map((p) => p.x * c + p.y * s),
          v = points.map((p) => p.y * c - p.x * s);
      final l = u.reduce(math.min),
          r = u.reduce(math.max),
          b = v.reduce(math.min),
          t = v.reduce(math.max);
      if (r - l < 3 || t - b < 3 || r - l > 245 || t - b > 245) continue;
      final x = ((l + r) * c - (b + t) * s) * .5,
          z = ((b + t) * c + (l + r) * s) * .5;
      output.add([
        int.parse(row['bin']),
        int.parse(row['construction_year'] ?? '0'),
        (10 * x).round(),
        (10 * z).round(),
        (10 * (r - l)).round(),
        (10 * (t - b)).round(),
        (10 * h).round(),
        (10000 * angle).round(),
      ]);
    }
  }
  output.sort((a, b) => a.first.compareTo(b.first));
  if (output.isEmpty) throw StateError('Empty Manhattan dataset');
  await File(
    'assets/manhattan.json',
  ).writeAsString('[\n${output.map(jsonEncode).join(",\n")}\n]\n');
  print('Packed ${output.length} building footprints.');
}
