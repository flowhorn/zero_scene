import 'dart:math' as math;

import 'package:scene_groom/scene_groom.dart';
import 'package:test/test.dart';

void main() {
  final roots = StrandGrid(
    columns: 3,
    rows: 2,
    x: -1,
    z: 2,
    width: 6,
    depth: 8,
  );
  final field = StrandSet(
    roots: roots,
    segments: 4,
    rootRadius: .1,
    tipRatio: .2,
    taperPower: 2,
    lean: .1,
    shortening: .25,
    colorA: (0, .5, 1),
    colorB: (1, .5, 0),
  );

  test('each row-major cell contains one reproducible root', () {
    expect(field.count, 6);
    expect(field.verticesPerStrip, 10);
    for (var i = 0; i < roots.count; i++) {
      final p = roots.rootAt(i);
      expect(p.seed, i);
      expect(((p.x + 1) / 2).floor(), i % 3);
      expect(((p.z - 2) / 4).floor(), i ~/ 3);
      expect(roots.rootAt(i), p);
    }
    expect(() => roots.rootAt(-1), throwsRangeError);
    expect(() => roots.rootAt(6), throwsRangeError);
  });

  test(
    '24-bit jitter matches the unsigned shader sequence, including wraparound',
    () {
      for (final (seed, x, z) in [
        (0, 6850960, 13701921),
        (301219, 11860186, 13689455),
        (0xffffffff, 14652633, 10215697),
      ]) {
        final grid = StrandGrid(
          columns: 1,
          rows: 1,
          x: 0,
          z: 0,
          width: 1,
          depth: 1,
          firstSeed: seed,
        );
        expect(grid.rootAt(0), (seed: seed, x: x / 16777216, z: z / 16777216));
      }
    },
  );

  test('bending fixes the root and tapers the guide to its tip', () {
    final p = roots.rootAt(3);
    final root = field.sample(3, 0, length: 2, bend: (.6, .8));
    expect((root.x, root.y, root.z, root.radius), (p.x, 0.0, p.z, .1));
    expect(root.color, field.colorA);
    final mid = field.sample(3, 2, length: 2, bend: (.6, .8), pigment: .25);
    expect(mid.radius, closeTo(.08, 1e-10));
    expect(mid.color, (.25, .5, .75));
    final tip = field.sample(3, 4, length: 2, bend: (.6, .8), radiusScale: 2);
    expect(tip.x, closeTo(p.x + 1.4, 1e-10));
    expect(tip.z, closeTo(p.z + 1.6, 1e-10));
    expect(tip.y, closeTo(1.5, 1e-10));
    expect(tip.radius, closeTo(.04, 1e-10));
  });

  test('bounds contain bent ribbons, even when tips dip below their roots', () {
    final box = field.bounds(maxLength: 2, maxBend: 3, maxRadiusScale: 2);
    expect(box.minY, -2.5);
    for (var i = 0; i < field.count; i++) {
      for (var j = 0; j <= field.segments; j++) {
        final p = field.sample(
          i,
          j,
          length: 2,
          heading: i * math.pi / 2,
          bend: (3 * math.cos(i), 3 * math.sin(i)),
          radiusScale: 2,
        );
        expect(p.x, inInclusiveRange(box.minX + p.radius, box.maxX - p.radius));
        expect(p.z, inInclusiveRange(box.minZ + p.radius, box.maxZ - p.radius));
        expect(p.y, inInclusiveRange(box.minY - 1e-10, box.maxY));
      }
    }
  });

  test('malformed fields and samples fail before reaching a renderer', () {
    expect(
      () => StrandGrid(
        columns: 2,
        rows: 1,
        x: 0,
        z: 0,
        width: 1,
        depth: 1,
        firstSeed: 0xffffffff,
      ),
      throwsRangeError,
    );
    expect(
      () => StrandGrid(columns: 0, rows: 1, x: 0, z: 0, width: 1, depth: 1),
      throwsRangeError,
    );
    expect(
      () => StrandSet(
        roots: roots,
        segments: 1,
        rootRadius: double.nan,
        colorA: field.colorA,
        colorB: field.colorB,
      ),
      throwsArgumentError,
    );
    expect(() => field.sample(2, 5, length: 1), throwsRangeError);
    expect(() => field.sample(2, 0, length: -1), throwsArgumentError);
    expect(() => field.bounds(maxLength: double.infinity), throwsArgumentError);
  });
}
