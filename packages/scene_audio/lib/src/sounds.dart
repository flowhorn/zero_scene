import 'dart:math' as math;
import 'dart:typed_data';

import 'synth.dart';

const _tau = 2 * math.pi;

/// Generated outdoor sounds. Every function returns the same samples on every
/// call. Loops last 4, 5, 10 or 20 seconds, so they fit into a longer scene.
abstract final class Sounds {
  // --- Backgrounds -------------------------------------------------------
  //
  // Steady noise tires the ear quickly. Backgrounds therefore come and go,
  // fall off towards the highs, and have next to nothing above 4 kHz.

  /// Moving air around the ears, in stereo: low, and almost still between
  /// gusts.
  static Sound wind() => Sound([
    for (final seed in [11, 12]) _wind(seed),
  ]).withRms(.1);

  static Float64List _wind(int seed) {
    const seconds = 10.0;
    final random = math.Random(seed);
    final slow = Drift(random, seconds, .4), fast = Drift(random, seconds, 1.5);
    final low = Filter.lowPass(200, q: .6), again = Filter.lowPass(300, q: .6);
    final rumble = Filter.highPass(70);
    return renderLoop(seconds, random, (n, t) {
      final push = .12 + .88 * math.pow(.75 * slow(t) + .25 * fast(t), 1.6);
      low.sweep(() => 150 + 260 * push, .6);
      again.sweep(() => 260 + 420 * push, .6);
      return rumble(push * again(low(n)));
    });
  }

  /// A tree in a breeze: leaves touching one by one, in flurries.
  static Sound leaves() {
    const seconds = 10.0;
    final random = math.Random(21);
    final flurry = Drift(random, seconds, .8);
    final out = Float64List((seconds * sampleRate).round());
    for (var i = 0; i < 260; i++) {
      var at = 0.0;
      do {
        at = random.nextDouble() * seconds;
      } while (random.nextDouble() > math.pow(flurry(at), 2.5));
      final size = random.nextDouble(), length = .035 + .07 * size;
      final touch = Filter.bandPass(2300 - 1300 * size, q: .9);
      final soft = Filter.lowPass(2400);
      mixInto(
        out,
        renderOnce(length, random, (n, t) {
          final u = t / length;
          return math.sin(math.pi * math.sqrt(u)) * (1 - u) * soft(touch(n));
        }),
        at,
        .15 + .85 * math.pow(random.nextDouble(), 2),
      );
    }
    return Sound([out]).withPeak(.6);
  }

  /// Open water close by, in stereo: slow swells that break up into drops.
  static Sound water() => Sound([
    for (final seed in [31, 32]) _laps(seed, 6),
  ]).withRms(.1);

  /// Small waves reaching a wall, with calm between them.
  static Sound lapping() => Sound([_laps(33, 5)]).withRms(.1);

  static Float64List _laps(int seed, int count) {
    const seconds = 10.0;
    final random = math.Random(seed);
    final out = Float64List((seconds * sampleRate).round());
    for (var i = 0; i < count; i++) {
      final at = (i + .6 * random.nextDouble()) * seconds / count;
      final length = 1.1 + .7 * random.nextDouble();
      final gain = .5 + .5 * random.nextDouble();
      final body = Filter.lowPass(500), again = Filter.lowPass(800);
      final clean = Filter.highPass(110);
      mixInto(
        out,
        renderOnce(length, random, (n, t) {
          final u = t / length;
          // The wave brightens as it arrives and darkens as it runs back.
          body.sweep(() => 220 + 480 * math.sin(math.pi * math.sqrt(u)), .7);
          final env = math.pow(math.sin(math.pi * math.pow(u, .6)), 2);
          return env * clean(again(body(n)));
        }),
        at,
        gain,
      );
      for (var k = 0; k < 4 + random.nextInt(4); k++) {
        mixInto(
          out,
          _drop(random),
          at + length * (.2 + .6 * random.nextDouble()),
          gain * (.03 + .09 * random.nextDouble()),
        );
      }
    }
    return out;
  }

  /// A bubble rings at a pitch set by its size and rises as it surfaces.
  static Float64List _drop(math.Random random) {
    final size = random.nextDouble();
    final hz = 1050 - 700 * size, decay = 45 - 20 * size;
    final rise = .1 + .3 * random.nextDouble();
    var phase = 0.0;
    return renderOnce(.16, random, (_, t) {
      phase += _tau * hz * (1 + rise * t * 9) / sampleRate;
      return math.sin(phase) * math.exp(-decay * t) * (1 - math.exp(-400 * t));
    });
  }

  /// A large city from far away, in stereo: one low murmur.
  static Sound city() => Sound([
    for (final seed in [41, 42]) _city(seed),
  ]).withRms(.1);

  static Float64List _city(int seed) {
    const seconds = 20.0;
    final random = math.Random(seed);
    final deep = Filter.lowPass(150), body = Filter.bandPass(230, q: .7);
    final soft = Filter.lowPass(420), clean = Filter.highPass(50);
    final a = Drift(random, seconds, .3), b = Drift(random, seconds, .4);
    return renderLoop(
      seconds,
      random,
      (n, t) => clean(
        soft((.3 + .7 * a(t)) * deep(n) + .5 * (.2 + .8 * b(t)) * body(n)),
      ),
    );
  }

  /// A street at the next corner: single cars passing, with gaps.
  static Sound street() {
    const seconds = 20.0;
    final random = math.Random(43);
    final out = Float64List((seconds * sampleRate).round());
    for (var i = 0; i < 5; i++) {
      final length = 2.8 + 1.4 * random.nextDouble();
      final pitch = 360 + 160 * random.nextDouble();
      final tone = 52 + 18 * random.nextDouble();
      final tyres = Filter.bandPass(pitch, q: .8), dark = Filter.lowPass(800);
      mixInto(
        out,
        renderOnce(length, random, (n, t) {
          final u = t / length, s = math.sin(math.pi * u);
          tyres.sweep(() => pitch * (1.1 - .2 * u), .8);
          return s * s * s * (dark(tyres(n)) + .05 * _engine(tone, t));
        }),
        (i + .7 * random.nextDouble()) * seconds / 5,
        .5 + .5 * random.nextDouble(),
      );
    }
    return Sound([out]).withRms(.1);
  }

  static double _engine(double hz, double t) {
    var v = 0.0;
    for (var k = 1; k <= 5; k++) {
      v += math.sin(_tau * hz * k * t + k * k) / k;
    }
    return v;
  }

  /// One car driving along: an engine over the murmur of its tyres.
  static Sound car() {
    const seconds = 4.0;
    final random = math.Random(45);
    final tyres = Filter.bandPass(420, q: .7), dark = Filter.lowPass(800);
    final shake = Drift(random, seconds, 7);
    return Sound([
      renderLoop(
        seconds,
        random,
        (n, t) =>
            .5 * dark(tyres(n)) + .06 * (.7 + .3 * shake(t)) * _engine(54, t),
      ),
    ]).withRms(.1);
  }

  /// A ferry's slow diesel.
  static Sound ferry() {
    const seconds = 4.0;
    final random = math.Random(46);
    final deck = Filter.lowPass(240);
    return Sound([
      renderLoop(seconds, random, (n, t) {
        // Five strokes a second, each a soft knock.
        final beat = t * 5 % 1;
        final knock = math.exp(-6 * beat) * (1 - math.exp(-30 * beat));
        final tone =
            .5 * math.sin(_tau * 60 * t) +
            math.sin(_tau * 90 * t) +
            .6 * math.sin(_tau * 150 * t);
        return .16 * tone * (.25 + knock) + .9 * knock * deck(n);
      }),
    ]).withRms(.1);
  }

  /// A dog catching its breath.
  static Sound pant() {
    const seconds = 4.0, breaths = 11;
    final random = math.Random(51);
    final out = Float64List((seconds * sampleRate).round());
    for (var i = 0; i < breaths; i++) {
      final gain = .6 + .4 * random.nextDouble();
      final shift = .94 + .12 * random.nextDouble();
      // Out through the open mouth, then back in: higher and quieter.
      for (final (at, length, low, high, level) in [
        (0.0, .18, 480.0, 1150.0, 1.0),
        (.19, .13, 800.0, 1700.0, .25),
      ]) {
        final a = Filter.bandPass(low * shift, q: 2);
        final b = Filter.bandPass(high * shift, q: 2);
        final soft = Filter.lowPass(1900);
        mixInto(
          out,
          renderOnce(length, random, (n, t) {
            final env = math.pow(math.sin(math.pi * t / length), 1.8);
            return env * soft(a(n) + .4 * b(n));
          }),
          i * seconds / breaths + at + .008 * random.nextDouble(),
          gain * level,
        );
      }
    }
    return Sound([out]).withRms(.1);
  }

  // --- Single sounds -----------------------------------------------------

  /// A soft paw on grass. Each [variant] differs a little.
  static Sound paw(int variant) => _step(600 + variant, .16, 118, .7, 950);

  /// A light foot on loose soil.
  static Sound foot(int variant) => _step(700 + variant, .19, 128, .8, 750);

  /// Four paws coming down together after a jump.
  static Sound landing() => _step(790, .3, 96, 1.2, 800);

  static Sound _step(
    int seed,
    double seconds,
    double hz,
    double thump,
    double rustle,
  ) {
    final random = math.Random(seed);
    final tune = .9 + .2 * random.nextDouble();
    final body = Filter.lowPass(330 * tune);
    final stems = Filter.bandPass(rustle * tune, q: .8);
    final tips = Filter.bandPass(rustle * 2.3 * tune, q: .9);
    final soft = Filter.lowPass(2600);
    // Stems give way one by one.
    final cracks = [
      for (var i = 0; i < 9; i++)
        (
          at: .006 + seconds * .62 * math.pow(random.nextDouble(), 1.5),
          gain: .3 + .7 * random.nextDouble(),
        ),
    ];
    var phase = 0.0;
    return Sound([
      renderOnce(seconds, random, (n, t) {
        phase +=
            _tau * hz * tune * (.62 + .38 * math.exp(-38 * t)) / sampleRate;
        var crackle = .25 * math.exp(-20 * t);
        for (final c in cracks) {
          final d = t - c.at;
          if (d > 0) crackle += c.gain * math.exp(-240 * d);
        }
        return thump * math.sin(phase) * math.exp(-31 * t) +
            thump * 1.3 * body(n) * math.exp(-44 * t) +
            crackle *
                soft(.7 * stems(n) + .25 * tips(n)) *
                math.exp(-4.5 * t / seconds);
      }),
    ]).withPeak(.8);
  }

  /// A dog's nose at work: a burst of short breaths.
  static Sound sniff() {
    final random = math.Random(61);
    final out = Float64List((.95 * sampleRate).round());
    for (var i = 0; i < 4; i++) {
      final a = Filter.bandPass(1100 + 150.0 * i, q: 1.5);
      final b = Filter.bandPass(2300, q: 1.1);
      final soft = Filter.lowPass(2800);
      mixInto(
        out,
        renderOnce(.105, random, (n, t) {
          final u = t / .105;
          return math.pow(math.sin(math.pi * math.sqrt(u)), 1.5) *
              soft(a(n) + .4 * b(n));
        }),
        .02 + .205 * i + .02 * random.nextDouble(),
        1 - .13 * i,
      );
    }
    return Sound([out]).withPeak(.8);
  }

  /// A liquid, rambling song of rising and falling whistles.
  static Sound robin() {
    final random = math.Random(71);
    final notes = <_Note>[];
    var at = 0.0;
    for (var phrase = 0; phrase < 4; phrase++) {
      final centre = 2250 + 750 * random.nextDouble();
      for (var i = 0; i < 2 + random.nextInt(2); i++) {
        final from = centre * (.86 + .3 * random.nextDouble());
        final length = .1 + .09 * random.nextDouble();
        notes.add((
          at: at,
          length: length,
          from: from,
          to: centre * (.86 + .34 * random.nextDouble()),
          bend: (random.nextDouble() - .35) * 420,
          flutter: random.nextDouble() < .3 ? 34.0 : 0,
          gain: .6 + .4 * random.nextDouble(),
        ));
        at += length + .015;
      }
      at += .2 + .12 * random.nextDouble();
    }
    return _song(notes, random);
  }

  /// Two clear notes, the second one lower.
  static Sound chickadee() => _song([
    (at: 0, length: .38, from: 3480, to: 3420, bend: 20, flutter: 0, gain: 1),
    (at: .5, length: .2, from: 2950, to: 2930, bend: 0, flutter: 0, gain: .85),
    (
      at: .715,
      length: .22,
      from: 2930,
      to: 2900,
      bend: 0,
      flutter: 0,
      gain: .8,
    ),
  ], math.Random(72));

  /// Three spaced notes that run into a trill.
  static Sound sparrow() {
    final random = math.Random(73);
    return _song([
      for (var i = 0; i < 3; i++)
        (
          at: .2 * i,
          length: .09,
          from: 3300.0,
          to: 2900.0,
          bend: 160.0,
          flutter: 0.0,
          gain: .8,
        ),
      for (var i = 0; i < 8; i++)
        (
          at: .66 + .085 * i,
          length: .07,
          from: 3700.0 - 40 * i,
          to: 3050.0 - 25 * i,
          bend: 0.0,
          flutter: 0.0,
          gain: .7 * (1 - .09 * i),
        ),
    ], random);
  }

  static Sound _song(List<_Note> notes, math.Random random) {
    final end = notes.map((n) => n.at + n.length).reduce(math.max);
    final out = Float64List(((end + .05) * sampleRate).round());
    for (final n in notes) {
      var phase = 0.0;
      final breath = Filter.bandPass(n.from, q: 3);
      mixInto(
        out,
        renderOnce(n.length, random, (noise, t) {
          final u = t / n.length;
          final hz =
              n.from +
              (n.to - n.from) * u +
              n.bend * math.sin(math.pi * u) +
              90 * math.sin(_tau * n.flutter * t);
          phase += _tau * hz / sampleRate;
          final env = math.pow(math.sin(math.pi * math.pow(u, .7)), 1.4);
          return env *
              (math.sin(phase) +
                  .05 * math.sin(2 * phase) +
                  .02 * breath(noise));
        }),
        n.at,
        n.gain,
      );
    }
    return Sound([
      withEchoes(out, [(.043, .2), (.091, .15), (.157, .1), (.23, .06)]),
    ]).withPeak(.8);
  }

  /// A herring gull: a run of falling, throaty cries.
  static Sound gull() {
    final random = math.Random(74);
    final out = Float64List((2.3 * sampleRate).round());
    for (final (at, length, pitch, gain) in [
      (.0, .52, 1.0, .8),
      (.62, .34, 1.1, 1.0),
      (.99, .32, 1.07, .9),
      (1.34, .3, 1.03, .75),
      (1.67, .3, .98, .55),
    ]) {
      var phase = 0.0;
      final throat = Filter.bandPass(1900 * pitch, q: 1.3);
      final mouth = Filter.bandPass(2700 * pitch, q: 2);
      final air = Filter.lowPass(2400);
      mixInto(
        out,
        renderOnce(length, random, (n, t) {
          final u = t / length;
          final hz =
              pitch *
              (620 + 480 * math.sin(math.pi * math.pow(u, .55)) - 130 * u);
          phase += _tau * hz * (1 + .006 * n) / sampleRate;
          var voice = 0.0;
          for (var k = 1; k <= 7; k++) {
            voice += math.sin(k * phase) / math.sqrt(k);
          }
          final env = math.min(1.0, u / .09) * math.pow(1 - u, .6);
          return env * air(.8 * throat(voice) + .3 * mouth(voice));
        }),
        at,
        gain,
      );
    }
    return Sound([
      withEchoes(out, [(.19, .14), (.41, .07)]),
    ]).withPeak(.8);
  }

  /// A short press on a car horn, with the street answering.
  static Sound horn() {
    final random = math.Random(81);
    final box = Filter.bandPass(700, q: .6), far = Filter.lowPass(1100);
    final dry = renderOnce(.34, random, (n, t) {
      var v = 0.0;
      for (var k = 1; k <= 9; k++) {
        v +=
            (math.sin(_tau * 415 * k * t) + math.sin(_tau * 512 * k * t + 1)) /
            k;
      }
      return far(box(v)) * math.min(1, t / .03) * math.min(1, (.34 - t) / .05);
    });
    return Sound([withEchoes(dry, _canyon, dull: 1500)]).withPeak(.8);
  }

  /// A siren several blocks away, rising and falling twice.
  static Sound siren() {
    final random = math.Random(82);
    final far = Filter.lowPass(900);
    var phase = 0.0;
    final dry = renderOnce(7.6, random, (n, t) {
      final wail = .5 - .5 * math.cos(_tau * t / 3.8);
      phase += _tau * (540 + 640 * math.pow(wail, .8)) / sampleRate;
      final voice =
          math.sin(phase) + .4 * math.sin(2 * phase) + .2 * math.sin(3 * phase);
      final s = math.sin(math.pi * t / 7.6);
      return far(voice) * s * (.75 + .25 * math.sin(_tau * .37 * t));
    });
    return Sound([withEchoes(dry, _canyon, dull: 1000)]).withPeak(.8);
  }

  static const _canyon = [
    (.061, .42),
    (.113, .34),
    (.187, .27),
    (.271, .2),
    (.389, .14),
    (.52, .09),
    (.71, .05),
  ];

  /// A ferry's horn, low enough to feel.
  static Sound shipHorn() {
    final random = math.Random(83);
    final pipe = Filter.lowPass(480);
    final dry = renderOnce(2.4, random, (n, t) {
      var v = 0.0;
      for (var k = 1; k <= 8; k++) {
        v +=
            (math.sin(_tau * 110 * k * t) +
                .8 * math.sin(_tau * 138.6 * k * t + k)) /
            k;
      }
      final env = math.min(1.0, t / .16) * math.min(1.0, (2.4 - t) / .5);
      return env * pipe(v);
    });
    return Sound([
      withEchoes(dry, [(.43, .22), (.97, .13), (1.6, .06)], dull: 700),
    ]).withPeak(.8);
  }
}

typedef _Note = ({
  double at,
  double length,
  double from,
  double to,
  double bend,
  double flutter,
  double gain,
});
