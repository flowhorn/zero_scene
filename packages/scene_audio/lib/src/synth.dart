import 'dart:math' as math;
import 'dart:typed_data';

/// Samples per second of every generated sound.
const sampleRate = 48000;

const _tau = 2 * math.pi;

/// A generated sound with one or two channels of equal length.
final class Sound {
  Sound(this.channels) {
    if (channels.isEmpty ||
        channels.length > 2 ||
        channels.any((c) => c.length != channels.first.length)) {
      throw ArgumentError('Expected one or two channels of equal length');
    }
  }

  final List<Float64List> channels;

  int get length => channels.first.length;
  double get seconds => length / sampleRate;

  double get peak =>
      channels.expand((c) => c).fold(0, (a, b) => math.max(a, b.abs()));

  /// The same sound scaled to a peak of [level].
  Sound withPeak(double level) => _scaled(level / peak);

  /// The same sound scaled to an average level. Suits steady backgrounds.
  /// Rare peaks above .98 are rounded off.
  Sound withRms(double level) {
    final power = channels.expand((c) => c).fold(0.0, (sum, v) => sum + v * v);
    final result = _scaled(
      level / math.sqrt(power / (length * channels.length)),
    );
    for (final channel in result.channels) {
      for (var i = 0; i < channel.length; i++) {
        final v = channel[i], over = v.abs() - .8;
        if (over > 0) channel[i] = v.sign * (.8 + .18 * _tanh(over / .18));
      }
    }
    return result;
  }

  Sound _scaled(double gain) {
    if (!gain.isFinite) throw StateError('The sound is silent');
    return Sound([
      for (final c in channels)
        Float64List.fromList([for (final v in c) v * gain]),
    ]);
  }

  /// 16-bit PCM in a WAV container.
  Uint8List toWav() => encodeWav(channels);
}

double _tanh(double x) => 1 - 2 / (math.exp(2 * x) + 1);

/// Encodes channels in the range -1 to 1. Values outside it are an error,
/// since clipping them would hide a mixing mistake.
Uint8List encodeWav(List<List<double>> channels) {
  final count = channels.length, frames = channels.first.length;
  final bytes = ByteData(44 + 2 * count * frames);
  void tag(int at, String text) {
    for (var i = 0; i < 4; i++) {
      bytes.setUint8(at + i, text.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  bytes.setUint32(4, bytes.lengthInBytes - 8, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  bytes
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, count, Endian.little)
    ..setUint32(24, sampleRate, Endian.little)
    ..setUint32(28, sampleRate * 2 * count, Endian.little)
    ..setUint16(32, 2 * count, Endian.little)
    ..setUint16(34, 16, Endian.little);
  tag(36, 'data');
  bytes.setUint32(40, 2 * count * frames, Endian.little);
  var at = 44;
  for (var i = 0; i < frames; i++) {
    for (final channel in channels) {
      final v = channel[i];
      if (!(v.abs() <= 1)) throw RangeError('Sample $i clips at $v');
      bytes.setInt16(at, (v * 32767).round(), Endian.little);
      at += 2;
    }
  }
  return bytes.buffer.asUint8List();
}

/// Second-order filter after Robert Bristow-Johnson's Audio EQ Cookbook.
final class Filter {
  Filter.lowPass(double hz, {double q = .707}) : this._(_low, hz, q);
  Filter.highPass(double hz, {double q = .707}) : this._(_high, hz, q);

  /// Unity gain at [hz].
  Filter.bandPass(double hz, {double q = 1}) : this._(_band, hz, q);

  Filter._(this._kind, double hz, double q) {
    tune(hz, q);
  }

  static const _low = 0, _high = 1, _band = 2;
  final int _kind;
  double _b0 = 0, _b1 = 0, _b2 = 0, _a1 = 0, _a2 = 0;
  double _s1 = 0, _s2 = 0;
  int _age = 0;

  void tune(double hz, double q) {
    final w = _tau * hz.clamp(10, sampleRate * .45) / sampleRate;
    final c = math.cos(w), alpha = math.sin(w) / (2 * q), a0 = 1 + alpha;
    final (b0, b1, b2) = switch (_kind) {
      _low => ((1 - c) / 2, 1 - c, (1 - c) / 2),
      _high => ((1 + c) / 2, -(1 + c), (1 + c) / 2),
      _ => (alpha, 0.0, -alpha),
    };
    _b0 = b0 / a0;
    _b1 = b1 / a0;
    _b2 = b2 / a0;
    _a1 = -2 * c / a0;
    _a2 = (1 - alpha) / a0;
  }

  /// Retunes now and then, which is enough for slow sweeps.
  void sweep(double Function() hz, double q) {
    if (_age++ & 63 == 0) tune(hz(), q);
  }

  double call(double x) {
    final y = _b0 * x + _s1;
    _s1 = _b1 * x - _a1 * y + _s2;
    _s2 = _b2 * x - _a2 * y;
    return y;
  }
}

/// Smooth random values from 0 to 1 that repeat after [seconds].
final class Drift {
  Drift(math.Random random, this.seconds, double hz)
    : _values = Float64List.fromList([
        for (var i = 0; i < math.max(2, (seconds * hz).round()); i++)
          random.nextDouble(),
      ]);

  final double seconds;
  final Float64List _values;

  double call(double t) {
    final x = (t / seconds % 1) * _values.length;
    final i = x.floor(), u = x - i;
    final a = _values[i % _values.length],
        b = _values[(i + 1) % _values.length];
    return a + (b - a) * u * u * (3 - 2 * u);
  }
}

/// Renders a loop without a seam. [sample] gets white noise and the time. The
/// noise repeats, and the filters run through the end of the loop before
/// recording starts, so they arrive at the beginning in the state they leave.
Float64List renderLoop(
  double seconds,
  math.Random random,
  double Function(double noise, double t) sample,
) {
  final count = (seconds * sampleRate).round();
  final noise = Float64List(count);
  for (var i = 0; i < count; i++) {
    noise[i] = 2 * random.nextDouble() - 1;
  }
  final out = Float64List(count);
  for (var i = -math.min(count, sampleRate); i < count; i++) {
    final v = sample(noise[i % count], (i % count) / sampleRate);
    if (i >= 0) out[i] = v;
  }
  return out;
}

/// Renders a sound that plays once. Both ends are faded to silence.
Float64List renderOnce(
  double seconds,
  math.Random random,
  double Function(double noise, double t) sample,
) {
  final count = (seconds * sampleRate).round();
  const attack = sampleRate ~/ 1000, release = sampleRate ~/ 100;
  return Float64List.fromList([
    for (var i = 0; i < count; i++)
      sample(2 * random.nextDouble() - 1, i / sampleRate) *
          math.min(1, i / attack) *
          math.min(1, (count - 1 - i) / release),
  ]);
}

/// Adds [sound] to [target] from [seconds] on, wrapping around the end.
void mixInto(
  Float64List target,
  Float64List sound,
  double seconds, [
  double gain = 1,
]) {
  final start = (seconds * sampleRate).round();
  for (var i = 0; i < sound.length; i++) {
    target[(start + i) % target.length] += sound[i] * gain;
  }
}

/// Repeats a sound through the open air: a few softened reflections. Each
/// echo is a delay in seconds and a gain.
Float64List withEchoes(
  Float64List dry,
  List<(double, double)> echoes, {
  double dull = 2200,
}) {
  final tail = echoes.map((e) => e.$1).reduce(math.max);
  final out = Float64List(dry.length + (tail * sampleRate).ceil() + 1)
    ..setAll(0, dry);
  for (final (delay, gain) in echoes) {
    final filter = Filter.lowPass(dull);
    final start = (delay * sampleRate).round();
    for (var i = 0; i < dry.length; i++) {
      out[start + i] += gain * filter(dry[i]);
    }
  }
  return out;
}
