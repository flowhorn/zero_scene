@TestOn('mac-os')
library;

import 'package:scene_metal/src/metal/generated/api.g.dart';
import 'package:scene_metal/vegetation.dart';
import 'package:scene_vegetation/scene_vegetation.dart';
import 'package:test/test.dart';

import 'fixtures/compute.dart';

void main() {
  test('Metal reproduces Dart grass roots and recursive tree shoots', () {
    final device = MTLCreateSystemDefaultDevice();
    if (device == null) {
      markTestSkipped('No Metal device');
      return;
    }
    final patch = GrassPatch();
    final tree = spreadingElm;
    const indices = [0, 63, 64, 143, 144, 319, 320, 1295];
    const stride = 7;
    final values = runKernel(
      device,
      '''
#include <metal_stdlib>
using namespace metal;
${meadowSource(MeadowWind())}
${grassRootSource(patch)}
${branchingTreeSource(tree)}
kernel void probe(device float* samples [[buffer(0)]], uint tid [[thread_position_in_grid]]){
  const uint indices[] = {${indices.join(',')}};
  uint i=indices[tid/$stride];
  GrassRoot blade=grassRoot(71,i);
  Limb twig=twigAt(i);
  float result[]={blade.offset.x,blade.offset.y,float(blade.retained),
                  twig.d.x,twig.d.y,twig.d.z,twig.radius.y};
  samples[tid]=result[tid%$stride];
}
''',
      'probe',
      List<double>.filled(indices.length * stride, 0),
    );
    for (final (j, i) in indices.indexed) {
      final root = patch.rootAt(i, patch: 71);
      final twig = tree.twigAt(i);
      final limb = tree.shoot(twig.path, depth: twig.depth);
      final expected = <double>[
        root.x + patch.size * .5,
        root.z + patch.size * .5,
        root.retained ? 1 : 0,
        limb.tip.$1,
        limb.tip.$2,
        limb.tip.$3,
        limb.radii.$2,
      ];
      for (final (k, v) in expected.indexed) {
        expect(
          values[j * stride + k],
          closeTo(v, .0001),
          reason: 'instance $i, component $k',
        );
      }
    }
  });
}
