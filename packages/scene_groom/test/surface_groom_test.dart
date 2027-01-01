import 'package:scene_groom/scene_groom.dart';
import 'package:test/test.dart';

void main() {
  final profile = StrandSet(
    roots: StrandGrid(
      columns: 2,
      rows: 1,
      x: 0,
      z: -1,
      width: 2,
      depth: 2,
      firstSeed: 0xfffffffa,
    ),
    segments: 2,
    rootRadius: .002,
    colorA: (0, 0, 0),
    colorB: (1, 1, 1),
  );
  final back = GroomRegion(surface: 'back', length: .019, layers: 2);
  final ear = GroomRegion(surface: 'ear', length: .034);
  test(
    'layered regions reuse cells with distinct seeds through uint32 max',
    () {
      final groom = SurfaceGroom(profile: profile, regions: [back, ear]);
      expect(groom.count, 6);
      expect(groom.layerCount, 3);
      for (var i = 0; i < groom.count; i++) {
        final root = groom.rootAt(i);
        expect(root.region, i < 4 ? back : ear);
        expect(root.seed, 0xfffffffa + i);
        expect(root.x.floor(), i % 2);
        expect(root.z, inInclusiveRange(-1, 1));
        expect(groom.rootAt(i), root);
      }
      expect(groom.rootAt(2).x, isNot(groom.rootAt(0).x));
      expect(() => groom.rootAt(6), throwsRangeError);
      expect(() => profile.roots.rootAt(0, layer: 3), throwsRangeError);
      expect(() => profile.roots.rootAt(0, layer: -1), throwsRangeError);
    },
  );
  test('invalid regions, repeated bindings and seed overflow are rejected', () {
    expect(() => GroomRegion(surface: ' ', length: 1), throwsArgumentError);
    expect(
      () => GroomRegion(surface: 'a', length: double.nan),
      throwsArgumentError,
    );
    expect(
      () => GroomRegion(surface: 'a', length: 1, clump: 1.2),
      throwsArgumentError,
    );
    for (final regions in <List<GroomRegion>>[
      [],
      [ear, ear],
      [back, ear, GroomRegion(surface: 'tail', length: .02)],
    ]) {
      expect(
        () => SurfaceGroom(profile: profile, regions: regions),
        throwsArgumentError,
      );
    }
  });
}
