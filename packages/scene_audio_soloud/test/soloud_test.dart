@Tags(['device'])
library;

import 'package:scene_audio/scene_audio.dart';
import 'package:scene_audio_soloud/scene_audio_soloud.dart';
import 'package:test/test.dart';

// Needs an audio output. Plays far below the level of hearing.
void main() {
  test('SoLoud plays, loops, seeks and ends voices', () async {
    final engine = await SoloudVmEngine.open();
    addTearDown(engine.close);
    final loop = await engine.loadClipFromBytes('car', Sounds.car().toWav());
    final step = await engine.loadClipFromBytes('paw', Sounds.paw(0).toWav());
    expect(loop.duration!.inMilliseconds, 4000);

    final background = engine.createVoice(loop)
      ..volume = 1e-4
      ..looping = true
      ..start()
      ..seek(const Duration(milliseconds: 3900));
    final single = engine.playOneShot(step, volume: 1e-4);
    for (var i = 0; i < 40; i++) {
      engine.onFrameCommit(.016);
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    expect(single.isPlaying, isFalse);
    expect(background.isPlaying, isTrue);
    expect(background.position, lessThan(const Duration(seconds: 2)));
    expect(engine.voices, [background]);
    background.stop();
    loop.dispose();
    expect(() => engine.createVoice(loop), throwsStateError);
  });

  test('the loudest loops share the voices that SoLoud has', () async {
    final engine = await SoloudVmEngine.open();
    addTearDown(engine.close);
    final car = await engine.loadClipFromBytes('car', Sounds.car().toWav());
    final robin = await engine.loadClipFromBytes(
      'robin',
      Sounds.robin().toWav(),
    );
    final loops = [
      for (var i = 1; i <= 24; i++)
        engine.createVoice(car)
          ..volume = i * 1e-4
          ..looping = true
          ..start(),
    ];
    engine.onFrameCommit(.016);
    expect(engine.activeVoices, SoloudVmEngine.maxVoices);

    // A single sound takes the place of a quiet loop, not of a loud one.
    final single = engine.playOneShot(robin, volume: 2e-3);
    final lost = engine.playOneShot(robin, volume: 1e-5);
    engine.onFrameCommit(.016);
    expect(single.isPlaying, isTrue);
    expect(lost.isPlaying, isFalse);
    expect(engine.activeVoices, SoloudVmEngine.maxVoices);

    // The quietest loop went on without a voice and comes back in place.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final before = loops.first.position;
    expect(before, greaterThan(const Duration(milliseconds: 250)));
    loops.first.volume = 1;
    engine.masterVolume = 1e-4;
    engine.onFrameCommit(.016);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(loops.every((v) => v.isPlaying), isTrue);
    expect(
      (loops.first.position - before).inMilliseconds,
      inInclusiveRange(0, 250),
    );
  });
}
