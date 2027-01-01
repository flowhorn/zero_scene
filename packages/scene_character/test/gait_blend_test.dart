import 'package:scene_character/scene_character.dart';
import 'package:test/test.dart';

void main() {
  const speeds = [1.0, 3.0];

  test('the blended stride covers the ground at the requested speed', () {
    for (var speed = .05; speed < 5; speed += .05) {
      final mix = mixGaits(speed, speeds);
      final covered =
          mix.rate * (mix.gaits[0] * speeds[0] + mix.gaits[1] * speeds[1]);
      expect(covered, closeTo(speed, 1e-9));
      expect(mix.idle + mix.gaits[0] + mix.gaits[1], closeTo(1, 1e-9));
    }
  });

  test('standing still is pure idle and weights have no jumps', () {
    expect(mixGaits(0, speeds).idle, 1);
    expect(mixGaits(1, speeds).gaits, [1, 0]);
    expect(mixGaits(3, speeds).gaits, [0, 1]);
    for (final edge in speeds) {
      final below = mixGaits(edge - 1e-6, speeds);
      final above = mixGaits(edge + 1e-6, speeds);
      expect(below.rate, closeTo(above.rate, 1e-5));
      for (var i = 0; i < 2; i++) {
        expect(below.gaits[i], closeTo(above.gaits[i], 1e-5));
      }
    }
  });
}
