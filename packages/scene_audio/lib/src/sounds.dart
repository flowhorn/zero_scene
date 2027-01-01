import 'dart:math' as math;
import 'dart:typed_data';

import 'synth.dart';

const _tau = 2 * math.pi;

/// Generated outdoor sounds. Every function returns the same samples on every
/// call. Loops last 4, 5, 10 or 20 seconds, so they fit into a longer scene.
abstract final class Sounds {
  // --- Backgrounds -------------------------------------------------------

  /// Moving air around the ears, in stereo.
  static Sound wind() => Sound([
    for (final seed in [11, 12]) _wind(seed),
  ]).withRms(.12);

  static Float64List _wind(int seed) {
    const seconds = 10.0;
    final random = math.Random(seed);
    final slow = Drift(random, seconds, .5), fast = Drift(random, seconds, 2.4);
    final tone = Drift(random, seconds, .4);
    final low = Filter.lowPass(300), body = Filter.bandPass(300);
    final edge = Filter.bandPass(800), rumble = Filter.highPass(45);
    return renderLoop(seconds, random, (n, t) {
      final push = .35 + .45 * slow(t) + .2 * fast(t);
      low.sweep(() => 160 + 420 * push, .6);
      body.sweep(() => 240 + 260 * tone(t), 1.1);
      edge.sweep(() => 620 + 520 * tone(t) * push, 2.2);
      return rumble(
        push * (1.5 * low(n) + .9 * body(n) + .55 * push * edge(n)),
      );
    });
  }

  /// A tree full of leaves: many small contacts, denser in a gust.
  static Sound leaves() => Sound([_foliage(21, 2300, 9200, 16)]).withRms(.1);

  /// Blades of grass brushing against each other. Softer than [leaves].
  static Sound grass() => Sound([_foliage(22, 1300, 5200, 9)]).withRms(.1);

  static Float64List _foliage(int seed, double low, double high, double hz) {
    const seconds = 10.0;
    final random = math.Random(seed);
    final swell = Drift(random, seconds, .7);
    final bands = [
      for (var i = 0; i < 4; i++)
        (
          filter: Filter.bandPass(
            low * math.pow(high / low, i / 3).toDouble(),
            q: 1.3,
          ),
          // Each band flutters by itself, like separate branches.
          flutter: Drift(random, seconds, hz * (1 + .4 * i)),
          sway: Drift(random, seconds, 1.3),
          gain: math.pow(.68, i).toDouble(),
        ),
    ];
    return renderLoop(seconds, random, (n, t) {
      var sum = 0.0;
      for (final b in bands) {
        final f = b.flutter(t);
        sum += b.gain * (.14 + b.sway(t) * f * f) * b.filter(n);
      }
      return sum * (.45 + .55 * swell(t));
    });
  }

  /// Open water close by, in stereo: a soft wash with bubbles in it.
  static Sound water() => Sound([
    for (final seed in [31, 32]) _water(seed, 420, 24),
  ]).withRms(.1);

  /// Small waves slapping against a wall.
  static Sound lapping() {
    const seconds = 10.0;
    final random = math.Random(33);
    final out = _water(34, 140, 9);
    for (var i = 0; i < out.length; i++) {
      out[i] *= .35;
    }
    for (var i = 0; i < 6; i++) {
      final slap = Filter.bandPass(360 + 340 * random.nextDouble(), q: .8);
      final foam = Filter.bandPass(1600, q: .9);
      final length = .9 + .5 * random.nextDouble();
      mixInto(
        out,
        renderOnce(length, random, (n, t) {
          final rise = math.min(1.0, t / .19);
          return rise * rise * (1.6 * slap(n) * math.exp(-5.5 * t)) +
              rise * rise * .22 * foam(n) * math.exp(-3.8 * t);
        }),
        (i + .7 * random.nextDouble()) * seconds / 6,
        .55 + .45 * random.nextDouble(),
      );
    }
    return Sound([out]).withRms(.1);
  }

  static Float64List _water(int seed, int bubbles, double hz) {
    const seconds = 10.0;
    final random = math.Random(seed);
    final swell = Drift(random, seconds, .6), chop = Drift(random, seconds, hz);
    final wash = Filter.bandPass(420, q: .5),
        hiss = Filter.bandPass(2100, q: .6);
    final deep = Filter.lowPass(170);
    final out = renderLoop(seconds, random, (n, t) {
      final s = .35 + .65 * swell(t), c = chop(t);
      return s * (.5 * wash(n) * (.5 + c) + .8 * deep(n) + .16 * c * hiss(n));
    });
    // A bubble rings at a pitch set by its size and rises as it surfaces.
    for (var i = 0; i < bubbles; i++) {
      final size = random.nextDouble();
      final hz = 380 * math.pow(7.5, 1 - size * .8).toDouble();
      final decay = 30 + 70 * (1 - size), rise = .1 + .5 * random.nextDouble();
      final gain = .17 * size * size * random.nextDouble() + .012;
      var phase = 0.0;
      mixInto(
        out,
        renderOnce(.13, random, (_, t) {
          phase += _tau * hz * (1 + rise * t * 9) / sampleRate;
          return math.sin(phase) * math.exp(-decay * t);
        }),
        random.nextDouble() * seconds,
        gain,
      );
    }
    return out;
  }

  /// A large city from far away, in stereo: engines, tyres and machines that
  /// have run together into one low murmur.
  static Sound city() => Sound([
    for (final seed in [41, 42]) _city(seed),
  ]).withRms(.1);

  static Float64List _city(int seed) {
    const seconds = 20.0;
    final random = math.Random(seed);
    final deep = Filter.lowPass(95), body = Filter.bandPass(210, q: .6);
    final tyres = Filter.bandPass(720, q: .7), clean = Filter.highPass(32);
    final a = Drift(random, seconds, .35), b = Drift(random, seconds, .5);
    final c = Drift(random, seconds, .6);
    return renderLoop(seconds, random, (n, t) {
      final hum =
          .012 * math.sin(_tau * 60 * t) + .008 * math.sin(_tau * 119.9 * t);
      return clean(
        1.7 * (.5 + .5 * a(t)) * deep(n) +
            .55 * (.4 + .6 * b(t)) * body(n) +
            .2 * (.25 + .75 * c(t)) * tyres(n) +
            hum,
      );
    });
  }

  /// A busy street at the next corner: cars passing one after another.
  static Sound street() {
    const seconds = 20.0;
    final random = math.Random(43);
    final out = _city(44);
    for (var i = 0; i < 11; i++) {
      final length = 2.6 + 2 * random.nextDouble();
      final pitch = 560 + 420 * random.nextDouble();
      final tyres = Filter.bandPass(pitch, q: .7), engine = Filter.lowPass(210);
      mixInto(
        out,
        renderOnce(length, random, (n, t) {
          final s = math.sin(math.pi * t / length), env = s * s * s;
          tyres.sweep(() => pitch * (1.12 - .24 * t / length), .7);
          return env * (.5 * tyres(n) + .8 * engine(n));
        }),
        (i + random.nextDouble()) * seconds / 11,
        .5 + .6 * random.nextDouble(),
      );
    }
    return Sound([out]).withRms(.1);
  }

  /// One car driving along: tyres on asphalt over a four-cylinder engine.
  static Sound car() {
    const seconds = 4.0;
    final random = math.Random(45);
    final tyres = Filter.bandPass(780, q: .55), road = Filter.lowPass(190);
    final shake = Drift(random, seconds, 7), soft = Filter.lowPass(420);
    return Sound([
      renderLoop(seconds, random, (n, t) {
        var engine = 0.0;
        for (var k = 1; k <= 5; k++) {
          engine += math.sin(_tau * 46 * k * t + k * k) / k;
        }
        return .55 * tyres(n) +
            .9 * road(n) +
            .075 * (.7 + .3 * shake(t)) * soft(engine);
      }),
    ]).withRms(.1);
  }

  /// A ferry's diesel and the water along its hull.
  static Sound ferry() {
    const seconds = 4.0;
    final random = math.Random(46);
    final deck = Filter.lowPass(260), wake = Filter.bandPass(900, q: .5);
    final swell = Drift(random, seconds, 1.2), low = Filter.lowPass(300);
    return Sound([
      renderLoop(seconds, random, (n, t) {
        // Eight strokes a second, each a short knock.
        final beat = t * 8 % 1;
        final knock = math.exp(-7 * beat) * (1 - math.exp(-60 * beat));
        final tone =
            math.sin(_tau * 48 * t) +
            .6 * math.sin(_tau * 72 * t) +
            .35 * math.sin(_tau * 120 * t);
        return .16 * tone * (.45 + .9 * knock) +
            1.1 * knock * deck(n) +
            .28 * (.5 + .5 * swell(t)) * wake(n) +
            .3 * low(n);
      }),
    ]).withRms(.12);
  }

  /// A dog catching its breath.
  static Sound pant() {
    const seconds = 4.0, breaths = 13;
    final random = math.Random(51);
    final out = Float64List((seconds * sampleRate).round());
    for (var i = 0; i < breaths; i++) {
      final gain = .75 + .25 * random.nextDouble();
      final shift = .94 + .12 * random.nextDouble();
      // Out through the open mouth, then back in: higher and quieter.
      for (final (at, length, low, high, level) in [
        (0.0, .17, 620.0, 1650.0, 1.0),
        (.165, .12, 1150.0, 2900.0, .42),
      ]) {
        final a = Filter.bandPass(low * shift, q: 2.2);
        final b = Filter.bandPass(high * shift, q: 2.4);
        final air = Filter.bandPass(4300, q: .7);
        mixInto(
          out,
          renderOnce(length, random, (n, t) {
            final u = t / length, env = math.pow(math.sin(math.pi * u), 1.4);
            return env * (a(n) + .62 * b(n) + .12 * air(n));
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
  static Sound paw(int variant) => _step(600 + variant, .16, 92, .5, 1900);

  /// A light foot on loose soil.
  static Sound foot(int variant) => _step(700 + variant, .19, 118, .75, 1250);

  /// Four paws coming down together after a jump.
  static Sound landing() => _step(790, .3, 74, 1.2, 1500);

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
                (.85 * stems(n) + .5 * tips(n)) *
                math.exp(-4.5 * t / seconds);
      }),
    ]).withPeak(.8);
  }

  /// A dog's nose at work: a burst of short breaths.
  static Sound sniff() {
    final random = math.Random(61);
    final out = Float64List((.95 * sampleRate).round());
    for (var i = 0; i < 4; i++) {
      final a = Filter.bandPass(1900 + 300.0 * i, q: 1.5);
      final b = Filter.bandPass(4700, q: 1.1);
      mixInto(
        out,
        renderOnce(.105, random, (n, t) {
          final u = t / .105;
          return math.pow(math.sin(math.pi * math.sqrt(u)), 1.5) *
              (a(n) + .8 * b(n));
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
    (at: 0, length: .38, from: 4080, to: 4010, bend: 20, flutter: 0, gain: 1),
    (at: .5, length: .2, from: 3460, to: 3440, bend: 0, flutter: 0, gain: .85),
    (
      at: .715,
      length: .22,
      from: 3440,
      to: 3400,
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
          from: 3900.0,
          to: 3300.0,
          bend: 160.0,
          flutter: 0.0,
          gain: .8,
        ),
      for (var i = 0; i < 13; i++)
        (
          at: .66 + .058 * i,
          length: .044,
          from: 5100.0 - 40 * i,
          to: 3700.0 - 25 * i,
          bend: 0.0,
          flutter: 0.0,
          gain: .75 * (1 - .045 * i),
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
          final env = math.pow(math.sin(math.pi * math.pow(u, .7)), .8);
          return env *
              (math.sin(phase) +
                  .09 * math.sin(2 * phase) +
                  .03 * math.sin(3 * phase) +
                  .05 * breath(noise));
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
      final mouth = Filter.bandPass(3300 * pitch, q: 2);
      mixInto(
        out,
        renderOnce(length, random, (n, t) {
          final u = t / length;
          final hz =
              pitch *
              (620 + 480 * math.sin(math.pi * math.pow(u, .55)) - 130 * u);
          phase += _tau * hz * (1 + .012 * n) / sampleRate;
          var voice = 0.0;
          for (var k = 1; k <= 7; k++) {
            voice += math.sin(k * phase) / math.sqrt(k);
          }
          final env = math.min(1.0, u / .09) * math.pow(1 - u, .6);
          return env * (.8 * throat(voice) + .5 * mouth(voice) + .1 * n * env);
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
    final box = Filter.bandPass(1150, q: .6);
    final dry = renderOnce(.34, random, (n, t) {
      var v = 0.0;
      for (var k = 1; k <= 9; k++) {
        v +=
            (math.sin(_tau * 415 * k * t) + math.sin(_tau * 512 * k * t + 1)) /
            k;
      }
      return box(v) * math.min(1, t / .012) * math.min(1, (.34 - t) / .05);
    });
    return Sound([withEchoes(dry, _canyon, dull: 1500)]).withPeak(.8);
  }

  /// A siren several blocks away, rising and falling twice.
  static Sound siren() {
    final random = math.Random(82);
    final far = Filter.lowPass(1500);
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
    final pipe = Filter.lowPass(620), air = Filter.bandPass(500, q: .5);
    final dry = renderOnce(2.4, random, (n, t) {
      var v = 0.0;
      for (var k = 1; k <= 8; k++) {
        v +=
            (math.sin(_tau * 110 * k * t) +
                .8 * math.sin(_tau * 138.6 * k * t + k)) /
            k;
      }
      final env = math.min(1.0, t / .16) * math.min(1.0, (2.4 - t) / .5);
      return env * (pipe(v) + .25 * air(n));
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
