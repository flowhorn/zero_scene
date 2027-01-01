import 'dart:math' as math;
import 'dart:typed_data';

import 'package:scene_audio/scene_audio.dart';
import 'package:test/test.dart';

final _loops = <String, Sound Function()>{
  'wind': Sounds.wind,
  'leaves': Sounds.leaves,
  'grass': Sounds.grass,
  'water': Sounds.water,
  'lapping': Sounds.lapping,
  'city': Sounds.city,
  'street': Sounds.street,
  'car': Sounds.car,
  'ferry': Sounds.ferry,
  'pant': Sounds.pant,
};

final _single = <String, Sound Function()>{
  for (var i = 0; i < 4; i++) ...{
    'paw$i': () => Sounds.paw(i),
    'foot$i': () => Sounds.foot(i),
  },
  'landing': Sounds.landing,
  'sniff': Sounds.sniff,
  'robin': Sounds.robin,
  'chickadee': Sounds.chickadee,
  'sparrow': Sounds.sparrow,
  'gull': Sounds.gull,
  'horn': Sounds.horn,
  'siren': Sounds.siren,
  'shipHorn': Sounds.shipHorn,
};

/// How sharply the curve bends at a sample. A click stands out here even
/// under loud, low sounds.
double _bend(Float64List c, int i) =>
    (c[(i + 1) % c.length] - 2 * c[i % c.length] + c[(i - 1) % c.length]).abs();

void main() {
  for (final MapEntry(:key, :value) in {..._loops, ..._single}.entries) {
    test('$key is repeatable, audible and below clipping', () {
      final sound = value();
      expect(sound.peak, inInclusiveRange(.2, .99));
      expect(sound.toWav(), value().toWav());
      for (final channel in sound.channels) {
        final mean = channel.reduce((a, b) => a + b) / channel.length;
        expect(mean.abs(), lessThan(.01));
      }
    });
  }

  for (final MapEntry(:key, :value) in _loops.entries) {
    test('$key loops without a click', () {
      final sound = value();
      expect(20 % sound.seconds, 0, reason: 'must fit into the scene loop');
      for (final channel in sound.channels) {
        // Compare the seam with the same second of sound around it.
        final around = [
          for (var i = -sampleRate ~/ 2; i < sampleRate ~/ 2; i++)
            _bend(channel, i % channel.length),
        ]..sort();
        final usual = around[(around.length * .999).floor()];
        for (var i = -2; i <= 2; i++) {
          expect(
            _bend(channel, i % channel.length),
            lessThanOrEqualTo(usual * 1.5 + 1e-6),
          );
        }
      }
    });
  }

  for (final MapEntry(:key, :value) in _single.entries) {
    test('$key starts and ends in silence', () {
      final sound = value().channels.single;
      expect(sound.first.abs(), lessThan(1e-3));
      expect(sound.last.abs(), lessThan(1e-3));
    });
  }

  test('a filter carried across the seam keeps a loop smooth', () {
    // A reset filter would jump here. This one arrives in its final state.
    final random = math.Random(1), low = Filter.lowPass(60);
    final loop = renderLoop(1, random, (n, _) => low(n));
    final step = (loop.first - loop.last).abs();
    final largest = [
      for (var i = 1; i < loop.length; i++) (loop[i] - loop[i - 1]).abs(),
    ].reduce(math.max);
    expect(step, lessThanOrEqualTo(largest));
  });

  test('WAV files refuse samples that would clip', () {
    expect(
      () => encodeWav([
        [0, 1.01],
      ]),
      throwsRangeError,
    );
    final file = encodeWav([
      [0, .5],
      [0, -1],
    ]);
    final data = ByteData.sublistView(file);
    expect(file.length, 52);
    expect(data.getUint16(22, Endian.little), 2);
    expect(data.getInt16(48, Endian.little), 16384);
    expect(data.getInt16(50, Endian.little), -32767);
  });
}
