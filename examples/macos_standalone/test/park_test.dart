@TestOn('mac-os')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:scene_metal/scene_metal.dart';
import 'package:test/test.dart';

import '../bin/downtown.dart' show flightSeconds;
import '../bin/park.dart';
import '../bin/park_grass.dart';

void main() {
  test(
    'the two lawn fields meet at the seam and keep the original draw budget',
    () {
      final near = parkGrass['nearGrass']!;
      final far = parkGrass['farGrass']!;
      expect(far.roots.z + far.roots.depth, near.roots.z);
      expect(
        far.roots.firstSeed,
        greaterThanOrEqualTo(near.roots.firstSeed + near.count),
      );
      expect((near.count, near.verticesPerStrip), (201600, 10));
      expect((far.count, far.verticesPerStrip), (115200, 6));
      expect(far.rootRadius, greaterThan(near.rootRadius));
    },
  );

  test('the camera loops continuously above the lawn', () {
    for (var i = 0; i < flightSeconds; i++) {
      final camera = parkCamera(i.toDouble());
      final next = parkCamera(i + flightSeconds.toDouble());
      expect(camera.lawn[17], inInclusiveRange(.18, .6));
      expect(
        camera.city.viewProjection.storage,
        orderedEquals(next.city.viewProjection.storage),
      );
      expect(camera.lawn.every((e) => e.isFinite), isTrue);
    }
  });

  test('the meadow and canopy move repeatably under a fixed camera', () async {
    final backend = installMetal(
      root: Directory.current,
      engine: Directory('../../packages/scene3d'),
      optimizations: MetalOptimization.values,
    );
    const w = 384, h = 216;
    final grass = await meadow(backend, w, h);
    addTearDown(grass.dispose);
    final target = backend.context.createTexture(.devicePrivate, w, h);
    final sky = backend.context.createTexture(.devicePrivate, 1, 1)
      ..overwrite(ByteData(4)..setUint32(0, 0x709bd0ff));
    addTearDown(() {
      backend.host.releaseTexture(target);
      backend.host.releaseTexture(sky);
    });
    final constants = parkCamera(0).lawn;
    Future<Uint8List> frame(double t) async {
      constants[19] = t;
      await grass.draw(target, sky, constants);
      return backend.readTextureAsync(target);
    }

    final before = await frame(0);
    final after = await frame(.8);
    var green = 0, moved = 0;
    for (int i = w * h * 3; i < w * h * 4; i += 4) {
      if (before[i + 1] > before[i] + 10 &&
          before[i + 1] > before[i + 2] + 10) {
        green++;
      }
      if ((before[i + 1] - after[i + 1]).abs() > 6) moved++;
    }
    expect(green, greaterThan(w * h * .15));
    expect(moved, greaterThan(w * h * .04));
    // At the start of the loop the crown frames the upper left. Check
    // movement separately so the much larger lawn cannot mask a static tree.
    var fluttering = 0;
    for (var y = 0; y < h ~/ 4; y++) {
      for (var x = 0; x < w ~/ 3; x++) {
        final g = 4 * (y * w + x) + 1;
        if ((before[g] - after[g]).abs() > 6) fluttering++;
      }
    }
    expect(fluttering, greaterThan(w * h * .005));

    // A leaf crosses the otherwise static blue sky beyond the crown.
    var drifting = 0;
    for (var y = 0; y < h * .41; y++) {
      for (var x = (w * .41).ceil(); x < w; x++) {
        final r = 4 * (y * w + x);
        if ((before[r] - after[r]).abs() > 25) drifting++;
      }
    }
    expect(drifting, greaterThan(0));

    // The overlay should stay sharp and bypass the photographic effects.
    final panel = backend.context.createTexture(.devicePrivate, 1, 1)
      ..overwrite(ByteData(4)..setUint32(0, 0xff0000ff));
    addTearDown(() => backend.host.releaseTexture(panel));
    await grass.draw(target, sky, constants, overlay: panel);
    final overlaid = await backend.readTextureAsync(target);
    final pixel = (w * 15 + (w * .9).round()) * 4;
    expect(overlaid.sublist(pixel, pixel + 4), [255, 0, 0, 255]);

    // A multisample resolve may round a channel up or down by one.
    final repeated = await frame(0);
    var difference = 0;
    for (int i = 0; i < before.length; i++) {
      difference += (before[i] - repeated[i]).abs();
    }
    expect(difference / before.length, lessThan(.01));
  });
}
