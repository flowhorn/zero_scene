import 'dart:math' as math;

import 'vegetation.dart';

/// The bend of the grass at a point, as in the Metal function `meadowGust`.
/// [phase] is the time in the scene loop as an angle. Sound can follow the
/// same wind that moves the plants.
(double, double) meadowGust(MeadowWind wind, double x, double z, double phase) {
  final wx = 3.1 * math.cos(2 * phase), wz = 3.1 * math.sin(2 * phase);
  final gust = _value(x * wind.gust + wx, z * wind.gust + wz);
  final curl = _value(wind.curl * z + wz * 1.72, -wind.curl * x + wx * 1.72);
  return (
    wind.strength * (.09 + .33 * gust * gust + .12 * (curl - .5)),
    wind.strength * .31 * (curl - .5),
  );
}

double _value(double x, double z) {
  double hash(double k) {
    var h = _fract(k * .1031);
    h *= h + 33.33;
    return _fract(h * (h + h));
  }

  double ease(double u) => u * u * (3 - 2 * u);
  double mix(double a, double b, double t) => a + (b - a) * t;
  final i = x.floorToDouble(), j = z.floorToDouble();
  final u = ease(x - i), v = ease(z - j), k = i + 317 * j;
  return mix(
    mix(hash(k), hash(k + 1), u),
    mix(hash(k + 317), hash(k + 318), u),
    v,
  );
}

double _fract(double x) => x - x.floorToDouble();
