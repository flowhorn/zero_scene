// Split the product to keep its low 32 bits exact on JavaScript targets.
int multiply32(int a, int b) =>
    ((a & 0xffff) * b + ((a >>> 16) * (b & 0xffff) << 16)) & 0xffffffff;

int mixSeed(int seed) {
  var x = seed & 0xffffffff;
  x = multiply32(x ^ (x >>> 16), 0x7feb352d);
  x = multiply32(x ^ (x >>> 15), 0x846ca68b);
  return x ^ (x >>> 16);
}

double randomRoot(int seed) => (mixSeed(seed) >>> 8) / 16777216;
