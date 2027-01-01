@TestOn('mac-os')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:scene_formats_groom/groom.dart';
import 'package:scene_metal/scene_metal.dart';
import 'package:test/test.dart';
import 'package:vector_math/vector_math.dart' show Matrix4, Vector4;

import '../bin/downtown.dart' show flightSeconds;
import '../bin/park.dart';
import '../bin/park_grass.dart';
import '../bin/park_puppy.dart';
import '../bin/park_skin.dart';

void main() {
  late final backend = installMetal(
    root: Directory.current,
    engine: Directory('../../packages/scene3d'),
    optimizations: MetalOptimization.values,
  );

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

  test('the coat round-trips and binds the expected puppy surfaces', () {
    final bytes = File('assets/puppy.groom.json').readAsBytesSync();
    final coat = readGroom(bytes);
    expect(
      jsonDecode(utf8.decode(writeGroom(coat))),
      jsonDecode(utf8.decode(bytes)),
    );
    expect(coat.regions.length, 23);
    expect(coat.count, 82944);
    expect(coat.topology, puppyTopology);
    expect(coat.regions.expand((r) => r.guides).length, 48);
    expect(coat.regions.fold<int>(0, (n, r) => n + r.undercoatLayers), 5);
    expect(coat.rootAt(0).region.surface, 'back');
    expect(coat.rootAt(coat.count - 1).region.surface, 'bridge');
    expect(puppyRegions(coat), contains('FurRegion'));
    final unknown = utf8.encode(
      utf8.decode(bytes).replaceFirst('"back"', '"mane"'),
    );
    expect(() => puppyRegions(readGroom(unknown)), throwsFormatException);
  });

  test('skin bindings cover both strip faces, the wrap seam and pole fans', () {
    double angle(double col) => col * math.pi / 16;
    double latitude(double row) => math.sin((row / 24 - .5) * math.pi);
    expect(puppyTriangle(angle(2.2), latitude(10.3)).indices, (322, 354, 323));
    expect(puppyTriangle(angle(2.8), latitude(10.7)).indices, (354, 323, 355));
    expect(puppyTriangle(angle(31.8), latitude(10.7)).indices, (383, 320, 352));
    expect(puppyTriangle(2 * math.pi, 0).indices, puppyTriangle(0, 0).indices);
    expect(puppyTriangle(0, -1).indices, (32, 1, 33));
    expect(puppyTriangle(0, 1).indices, (736, 768, 737));
    expect(puppyTriangle(0, -1).weights, (0, 1, 0));
    expect(puppyTriangle(0, 1).weights, (0, 1, 0));
  });

  test('packed roots address live skin triangles and reject stale meshes', () {
    final text = File('assets/puppy.groom.json').readAsStringSync();
    final coat = readGroom(utf8.encode(text));
    final data = puppyBindings(coat);
    expect(data.lengthInBytes, (coat.count + whiskerCount) * 64);
    final words = Uint32List.sublistView(data);
    final floats = Float32List.sublistView(data);
    for (var i = 0; i < coat.count + whiskerCount; i++) {
      final j = 16 * i, bits = words[j];
      final a = bits & 1023, b = (bits >> 10) & 1023, c = bits >> 20;
      final sum = floats[j + 1] + floats[j + 2] + floats[j + 3];
      if (a >= 800 ||
          b >= 800 ||
          c >= 800 ||
          a == b ||
          b == c ||
          c == a ||
          !sum.isFinite ||
          (sum - 1).abs() > 1e-6) {
        fail('Invalid triangle or weights for root $i');
      }
    }
    for (final stale in [
      text.replaceFirst(puppyTopology, 'another-layout'),
      text.replaceFirst('[695, 727, 696]', '[695, 727, 799]'),
    ]) {
      expect(
        () => puppyBindings(readGroom(utf8.encode(stale))),
        throwsFormatException,
      );
    }
  });

  test('puppy stays in view, rests and closes its loop', () {
    expect(puppyPose(0), puppyPose(flightSeconds.toDouble()));
    expect(puppyPose(-.25), puppyPose(flightSeconds - .25));
    final a = puppyPose(.2), b = puppyPose(1.4);
    expect((a.x, a.z, a.stride), (b.x, b.z, b.stride));
    expect(b.run, 0);
    expect(b.attention, 1);
    var previous = puppyPose(0);
    for (var i = 0; i <= flightSeconds * 30; i++) {
      final time = i / 30;
      final dog = puppyPose(time);
      final camera = parkCamera(time);
      final vp = Matrix4.fromFloat32List(
        Float32List.sublistView(camera.lawn, 0, 16),
      );
      for (final offset in [-.38, .38]) {
        final clip = vp.transform(
          Vector4(
            dog.x + math.sin(dog.yaw) * offset,
            .32,
            dog.z + math.cos(dog.yaw) * offset,
            1,
          ),
        );
        expect(clip.w, greaterThan(0));
        expect((clip.x / clip.w).abs(), lessThan(.9), reason: 'time $time');
      }
      expect(
        math.cos(dog.yaw - previous.yaw),
        greaterThan(.9),
        reason: 'time $time',
      );
      expect(dog.run, inInclusiveRange(0, 1));
      previous = dog;
    }
  });

  test('running paws stay planted through each ground contact', () {
    final block = Float32List(48);
    final planted = List<math.Point<double>?>.filled(4, null);
    final counts = List<int>.filled(4, 0);
    for (var i = 0; i < flightSeconds * 60; i++) {
      writePuppyPose(block, i / 60);
      final c = math.cos(block[22]), s = math.sin(block[22]);
      for (var leg = 0; leg < 4; leg++) {
        final k = 32 + 4 * leg;
        // Only the stance phase at full speed, outside a jump.
        if (block[24] != 1 || block[27] > 0 || block[k + 1] > .041001) {
          planted[leg] = null;
          continue;
        }
        final point = math.Point(
          block[20] + block[k] * c + block[k + 2] * s,
          block[21] + block[k + 2] * c - block[k] * s,
        );
        if (planted[leg] case final previous?) {
          expect(point.distanceTo(previous), lessThan(.0001));
          counts[leg]++;
        } else {
          planted[leg] = point;
        }
      }
    }
    expect(counts, everyElement(greaterThan(100)));
    expect(parkCamera(1.2).lawn[28], 1); // Play bow
    expect(parkCamera(12.9).lawn[29], 1); // Sniff
    expect(parkCamera(6.67).lawn[27], 1); // Leap
    expect(parkCamera(6.67, puppy: false).lawn.skip(20), everyElement(0));
  });

  test(
    'the moving coat renders in front of the lawn and can be disabled',
    () async {
      const w = 384, h = 216;
      final target = backend.context.createTexture(.devicePrivate, w, h);
      final sky = backend.context.createTexture(.devicePrivate, 1, 1)
        ..overwrite(ByteData(4)..setUint32(0, 0x709bd0ff));
      addTearDown(() {
        backend.host.releaseTexture(target);
        backend.host.releaseTexture(sky);
      });
      final empty = await meadow(backend, w, h, puppy: false);
      addTearDown(empty.dispose);
      final park = await meadow(backend, w, h);
      addTearDown(park.dispose);
      final constants = parkCamera(0).lawn;
      Future<Uint8List> render(MetalStrandLayer layer) async {
        await layer.draw(target, sky, constants);
        return backend.readTextureAsync(target);
      }

      final lawn = await render(empty);
      final resting = await render(park);
      // Keep the eye, wind and foliage fixed while advancing only the dog.
      constants.setAll(20, parkCamera(2.4).lawn.skip(20));
      final running = await render(park);
      int changed(Uint8List a, Uint8List b) {
        var pixels = 0;
        for (var i = 0; i < a.length; i += 4) {
          if ((a[i] - b[i]).abs() > 25) pixels++;
        }
        return pixels;
      }

      expect(changed(resting, lawn), greaterThan(w * h * .02));
      expect(changed(resting, running), greaterThan(w * h * .03));
      expect(changed(lawn, await render(empty)), 0);
    },
  );

  test('the meadow and canopy move repeatably under a fixed camera', () async {
    const w = 384, h = 216;
    final grass = await meadow(backend, w, h, puppy: false);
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
