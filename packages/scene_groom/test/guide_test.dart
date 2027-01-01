import 'package:scene_groom/scene_groom.dart';
import 'package:test/test.dart';

void main() {
  const mesh = <GroomVector>[(0, 0, 0), (2, 0, 0), (0, 2, 0)];
  GroomGuide guide(GroomVector weights, double z) => GroomGuide(
    root: TriangleBinding((0, 1, 2), weights),
    first: (0, 1, 0),
    second: (1, 1, 0),
    tip: (1, 0, z),
  );

  test('the same binding follows a non-rigidly deformed face', () {
    final root = TriangleBinding((0, 1, 2), (.25, .5, .25));
    expect(root.resolve(mesh), (1, .5, 0));
    expect(root.resolve([(1, 2, 3), (3, 2, 5), (1, 6, 3)]), (2, 3, 4));
    expect(() => root.resolve(mesh.sublist(1)), throwsRangeError);
  });
  test('cubic offsets have pinned roots and analytic tangents', () {
    final curve = guide((.25, .25, .5), 0);
    expect(curve.sample(0), (offset: (0, 0, 0), tangent: (0, 3, 0)));
    expect(curve.sample(.5), (offset: (.5, .75, 0), tangent: (1.5, 0, 0)));
    expect(curve.sample(1), (offset: (1, 0, 0), tangent: (0, -3, 0)));
    expect(() => curve.sample(double.nan), throwsArgumentError);
  });
  test('controls interpolate in rest space and reproduce guide anchors', () {
    final a = guide((1, 0, 0), -1), b = guide((0, 1, 0), 1);
    final field = GuideField(mesh, [a, b]);
    expect(field.controlsAt((0, 0, 0)).tip, a.tip);
    expect(field.controlsAt((2, 0, 0)).tip, b.tip);
    expect(field.controlsAt((1, 0, 0)).tip, (1, 0, 0));
    expect(field.controlsAt((.5, 0, 0)).tip.$3, closeTo(-.8, 1e-8));
  });
  test('reject invalid barycentrics and singular curve ends', () {
    for (final weights in <GroomVector>[
      (0, 0, 0),
      (-1, 1, 1),
      (double.nan, 0, 1),
    ]) {
      expect(() => guide(weights, 0), throwsArgumentError);
    }
    expect(() => TriangleBinding((1, 1, 2), (1, 0, 0)), throwsArgumentError);
    expect(() => GuideField(mesh, []), throwsArgumentError);
    expect(
      () => GroomGuide(
        root: TriangleBinding((0, 1, 2), (1, 0, 0)),
        first: (.2, .3, 0),
        second: (1, 1, 1),
        tip: (1, 1, 1),
      ),
      throwsArgumentError,
    );
  });
}
