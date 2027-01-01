import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

Future<void> main(List<String> args) => build(args, (input, output) async {
  if (!input.config.buildCodeAssets) return;
  final os = input.config.code.targetOS;
  if (os != OS.macOS && os != OS.iOS) return;

  await CBuilder.library(
    name: 'scene_metal',
    assetName: 'src/metal/generated/metal.g.dart',
    language: .objectiveC,
    sources: ['native/metal.m'],
    frameworks: ['Foundation', 'Metal', 'QuartzCore'],
    flags: [
      '-fobjc-arc',
      '-Wno-deprecated-declarations',
      '-Wno-unguarded-availability-new',
    ],
  ).run(input: input, output: output);
  output.dependencies.add(input.packageRoot.resolve('native/metal_bindings.h'));
  output.dependencies.add(
    input.packageRoot.resolve('lib/src/metal/generated/metal.g.m'),
  );
});
