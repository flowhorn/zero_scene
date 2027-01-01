import 'package:scene_vegetation/scene_vegetation.dart';
import 'package:test/test.dart';

void main() {
  test('default grass keeps its root sequence across the LOD boundary', () {
    final field = GrassPatch();
    // Sample both sides of the coarse draw cutoff with a wrapping patch ID.
    for (final (index, seed, x, z, retained) in [
      (143, 763773876, .9030280191368527, .9128592816988625, true),
      (144, 1068051082, -.8370311934418149, -.8953540698687236, false),
    ]) {
      final root = field.rootAt(index, patch: 0xffffffff);
      expect((root.seed, root.retained), (seed, retained));
      expect(root.x, closeTo(x, 1e-12));
      expect(root.z, closeTo(z, 1e-12));
    }
  });

  test('nested grids retain a randomly chosen blade in each coarse cell', () {
    final field = GrassPatch(jitter: 0);
    expect((field.near.count, field.far.count), (1296, 144));
    final cells = <(int, int)>{},
        survivors = <(int, int)>{},
        slots = <(int, int)>{};
    for (int i = 0; i < field.near.count; i++) {
      final root = field.rootAt(i, patch: 127);
      final x = ((root.x + 1) * 18).floor(), z = ((root.z + 1) * 18).floor();
      cells.add((x, z));
      expect(root.retained, i < field.far.count);
      if (root.retained) {
        survivors.add((x ~/ 3, z ~/ 3));
        slots.add((x % 3, z % 3));
      }
    }
    expect(cells, hasLength(1296));
    expect(survivors, hasLength(144));
    expect(slots, hasLength(9));
  });

  test('patch wrapping stays local, stable and independent across patches', () {
    final field = GrassPatch(fineCells: 16, coarseCells: 4, size: 3);
    for (int i = 0; i < field.near.count; i++) {
      final root = field.rootAt(i, patch: 0xffffffff);
      expect(root, field.rootAt(i, patch: 0xffffffff));
      expect(root.seed, isNot(field.rootAt(i, patch: 0).seed));
      for (final v in [root.x, root.z]) {
        expect(v, greaterThanOrEqualTo(-1.5));
        expect(v, lessThan(1.5));
      }
    }
    expect(() => field.rootAt(field.near.count, patch: 0), throwsRangeError);
    expect(() => GrassPatch(fineCells: 35), throwsArgumentError);
    expect(() => MeadowWind(strength: double.nan), throwsArgumentError);
  });

  test(
    'crown dimensions match the terrain builder and preserve leaf budgets',
    () {
      final tree = TreeCrown();
      expect((tree.nearStrips, tree.farStrips), (3264, 960));
      expect(tree.centerHeight(5), closeTo(8.6, 1e-8));
      expect(tree.radiusForHeight(13.6), closeTo(5, 1e-8));
      expect(tree.lod.level(38.9), 0);
      expect(tree.lod.level(1, reflection: true), 1);
      expect(tree.lod.level(39), 1);
      expect(tree.lod.level(104), 1);
      expect(tree.lod.level(104.1), isNull);
      expect(() => TreeCrown(leaves: 4, coarseLeaves: 5), throwsRangeError);
      expect(
        () => VegetationLod(
          blendStart: 2,
          coarse: 1,
          fadeStart: 3,
          fadeEnd: 4,
          cull: 5,
        ),
        throwsArgumentError,
      );
    },
  );

  test('elm generations start at the expected strip offsets', () {
    final elm = spreadingElm;
    expect((elm.limbStrips, elm.ringVertices), (480, 42));
    expect((elm.twigCount, elm.tips, elm.leafCount), (1344, 1024, 32768));
    expect(elm.twigAt(63), (depth: 1, path: 63));
    expect(elm.twigAt(64), (depth: 2, path: 0));
    expect(elm.twigAt(320), (depth: 3, path: 0));
    expect(elm.twigAt(1343), (depth: 3, path: 1023));
    expect(() => elm.twigAt(1344), throwsRangeError);
    expect(() => elm.shoot(1024, depth: 3), throwsRangeError);
    expect(elm.shoot(0, depth: 0), same(elm.limbs[8]));
  });

  test('tip buds stay connected to the parent for every elm generation', () {
    final elm = spreadingElm;
    int count = elm.terminals;
    for (int depth = 1; depth <= elm.generations; depth++) {
      for (int i = 0; i < count; i++) {
        final parent = elm.shoot(i, depth: depth - 1);
        final child = elm.shoot(3 * count + i, depth: depth);
        expect(child.base, parent.tip);
        expect(child.pointAt(0), child.base);
        expect(child.pointAt(1), child.tip);
        expect(child.radii.$2, closeTo(child.radii.$1 * elm.taper, 1e-10));
      }
      count *= 4;
    }
  });
}
