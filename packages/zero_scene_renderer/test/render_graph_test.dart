import 'package:test/test.dart';
import 'package:zero_scene_renderer/zero_scene_renderer.dart';

void main() {
  late RenderGraph<List<String>> graph;
  setUp(() => graph = RenderGraph<List<String>>());
  void pass(
    String name,
    GraphResource output, [
    List<GraphResource> reads = const [],
  ]) => graph.pass(
    name,
    reads: reads,
    writes: [output],
    encode: (frame) => frame.add(name),
  );

  test('schedule once per dependency and prune unused work', () {
    final src = graph.resource('camera', imported: true);
    final a = graph.buffer('shared', 16),
        b = graph.resource('lit'),
        c = graph.resource('edges');
    final out = graph.resource('color'), dead = graph.buffer('unused', 100);
    pass('compose', out, [b, c]);
    pass('edges', c, [a]);
    pass('unused', dead);
    pass('light', b, [a]);
    pass('transform', a, [src]);
    final plan = graph.compile([out]);
    final log = <String>[];
    plan.encode(log);
    expect(log, ['transform', 'light', 'edges', 'compose']);
    expect(plan.passes, log);
    expect(plan.bufferSizes, [16]);
    expect(() => plan.slot(dead), throwsArgumentError);
  });

  test('reuse only disjoint scratch and preserve requested outputs', () {
    final a = graph.buffer('a', 16),
        b = graph.buffer('b', 32),
        c = graph.buffer('c', 64);
    pass('a', a);
    pass('b', b, [a]);
    pass('c', c, [b]);
    final plan = graph.compile([c]);
    expect(plan.slot(a), plan.slot(c));
    expect(plan.slot(a), isNot(plan.slot(b)));
    expect(plan.bufferSizes, [64, 32]);
    final exported = graph.compile([c, a]);
    expect(exported.bufferSizes, [16, 32, 64]);
    expect(plan.bufferSizes, [64, 32]);
  });

  test('reject missing producers and dependency cycles', () {
    final a = graph.resource('a'), b = graph.resource('b');
    pass('a', a, [b]);
    expect(() => graph.compile([a]), throwsStateError);
    pass('b', b, [a]);
    expect(() => graph.compile([b]), throwsStateError);
  });

  test('require distinct local outputs and one producer per value', () {
    final a = graph.resource('a'),
        external = graph.resource('src', imported: true);
    final other = RenderGraph<int>().resource('a');
    expect(() => pass('bad', a, [other]), throwsArgumentError);
    expect(() => pass('bad', external), throwsStateError);
    expect(
      () => graph.pass('bad', writes: [a, a], encode: (_) {}),
      throwsArgumentError,
    );
    pass('produce', a);
    expect(() => pass('overwrite', a), throwsStateError);
    expect(() => pass('produce', graph.resource('b')), throwsArgumentError);
    expect(() => graph.buffer('zero', 0), throwsRangeError);
    expect(() => graph.compile([]), throwsArgumentError);
  });
}
