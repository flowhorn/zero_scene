/// Deterministic sampling shared by strand grids and procedural vegetation.
library;

/// The low 32 bits of an unsigned product, including on JavaScript targets.
int multiply32(int a, int b) =>
    ((a & 0xffff) * b + ((a >>> 16) * (b & 0xffff) << 16)) & 0xffffffff;

/// Permutes the low 32 bits of [seed] using the same operations as the GPU.
int mixSeed(int seed) {
  var x = seed & 0xffffffff;
  x = multiply32(x ^ (x >>> 16), 0x7feb352d);
  x = multiply32(x ^ (x >>> 15), 0x846ca68b);
  return x ^ (x >>> 16);
}

/// A reproducible 24-bit sample in [0, 1) for a strand or shoot.
double randomRoot(int seed) => (mixSeed(seed) >>> 8) / 16777216;
