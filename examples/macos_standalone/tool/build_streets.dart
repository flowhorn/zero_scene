// Normalize NYC Street Centerline and the 2015 Street Tree Census to the
// same local metre coordinates as build_manhattan.dart.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

Future<void> main(List<String> args) async {
  final client = HttpClient();
  Future<List> load(
    String file,
    String dataset,
    Map<String, String> query,
  ) async {
    if (args.isNotEmpty) {
      return jsonDecode(await File('${args.single}/$file.json').readAsString())
          as List;
    }
    final uri = Uri.https(
      'data.cityofnewyork.us',
      '/resource/$dataset.json',
      query,
    );
    final response = await (await client.getUrl(uri)).close();
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}', uri: uri);
    }
    return jsonDecode(await response.transform(utf8.decoder).join()) as List;
  }

  List<int> local(num lon, num lat) {
    final east = (lon + 74.01318) * 84503, north = (lat - 40.713) * 111055;
    return [
      (-9.58 * north - 2.87 * east).round(),
      (2.87 * north - 9.58 * east).round(),
    ];
  }

  bool near(List<int> p) =>
      p.first.abs() < 10500 && p.last >= -10500 && p.last < 5000;
  try {
    final streets = await load('streets', 'inkn-q76z', {
      r'$where': 'within_box(the_geom,40.729,-74.027,40.696,-73.99)',
      r'$limit': '10000',
    });
    final trees = await load('trees', 'uvpi-gqnh', {
      r'$select': 'tree_id,tree_dbh,latitude,longitude',
      r'$where':
          "latitude between 40.696 and 40.729 AND longitude between -74.027 and -73.99 AND status='Alive'",
      r'$limit': '20000',
    });
    final roads = <List<int>>[], plants = <List<int>>[];
    for (final row in streets) {
      if (!['1', '2', '8', '10'].contains(row['rw_type']) ||
          row['boroughcode'] != '1') {
        continue;
      }
      final width = (double.tryParse(row['streetwidth'] ?? '') ?? 0) * 3.048;
      for (final line in row['the_geom']['coordinates'] as List) {
        final points = [for (final xy in line) local(xy[0], xy[1])];
        if (!points.any(near) || points.length < 2) continue;
        final lanes = math.max(
          1,
          int.tryParse(row['number_travel_lanes'] ?? '') ?? 1,
        );
        roads.add([
          int.parse(row['physicalid']),
          (width > 8 ? width.round() : lanes * 33 + 34).clamp(48, 310),
          lanes,
          row['trafdir'] == 'TW' ? 1 : 0,
          for (final p in points) ...p,
        ]);
      }
    }
    for (final row in trees) {
      final p = local(
        double.parse(row['longitude']),
        double.parse(row['latitude']),
      );
      if (near(p)) {
        plants.add([
          int.parse(row['tree_id']),
          ...p,
          int.parse(row['tree_dbh']),
        ]);
      }
    }
    if (roads.isEmpty || plants.isEmpty) {
      throw FormatException('Empty street data');
    }
    for (final rows in [roads, plants]) {
      rows.sort((a, b) => a.first.compareTo(b.first));
    }
    await File('assets/streets.json.gz').writeAsBytes(
      gzip.encode(utf8.encode(jsonEncode({'roads': roads, 'trees': plants}))),
    );
    print('${roads.length} roads, ${plants.length} trees');
  } finally {
    client.close();
  }
}
