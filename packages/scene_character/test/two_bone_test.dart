import 'package:scene_character/scene_character.dart';
import 'package:test/test.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  final root = Vector3(0, 1, 0);
  final middle = Vector3(0, .5, .1), end = Vector3(0, 0, 0);
  final upper = middle.distanceTo(root), lower = end.distanceTo(middle);

  void expectBones(({Vector3 middle, Vector3 end}) pose) {
    expect(pose.middle.distanceTo(root), closeTo(upper, 1e-6));
    expect(pose.end.distanceTo(pose.middle), closeTo(lower, 1e-6));
  }

  test('reaches the target and keeps bending forward', () {
    for (final target in [
      Vector3(0, .2, 0),
      Vector3(.3, .2, .1),
      Vector3(-.2, .1, -.4),
    ]) {
      final pose = solveTwoBone(
        root: root,
        middle: middle,
        end: end,
        target: target,
      );
      expectBones(pose);
      expect(pose.end.distanceTo(target), lessThan(1e-6));
      final straight = root + (target - root) * .5;
      expect((pose.middle - straight).z, greaterThan(0));
    }
  });

  test('the current end position is a fixed point', () {
    final pose = solveTwoBone(
      root: root,
      middle: middle,
      end: end,
      target: end,
    );
    expect(pose.middle.distanceTo(middle), lessThan(1e-6));
  });

  test('a target that is too far or too close gives the nearest pose', () {
    final far = solveTwoBone(
      root: root,
      middle: middle,
      end: end,
      target: Vector3(0, -9, 0),
    );
    expectBones(far);
    expect(far.end.y, closeTo(1 - upper - lower, 1e-6));
    final straight = solveTwoBone(
      root: root,
      middle: far.middle,
      end: far.end,
      target: Vector3(0, .2, 0),
    );
    expectBones(straight);
    final short = solveTwoBone(
      root: Vector3.zero(),
      middle: Vector3(0, -1, 0),
      end: Vector3(.2, -1, 0),
      target: Vector3(0, -.1, 0),
    );
    expect(short.end.length, closeTo(.8, 1e-6));
  });
}
