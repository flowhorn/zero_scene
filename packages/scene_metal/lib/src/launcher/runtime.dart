import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

// knopp/flutter_zero 2750f4fc9e845f498151c1cb9b2aaab876158361.
// Update the SDK byte ranges and digests together with the engine.
const _engine = 'b62b9c7c4cbc13604b7b1dba48f9cd157e814671';
const _base =
    'https://engine.flutter0.dev/flutter_infra_release/flutter/$_engine';

void runTool(String command, List<String> args) {
  final result = Process.runSync(command, args);
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  if (result.exitCode != 0) {
    throw ProcessException(command, args, 'Build tool failed', result.exitCode);
  }
}

Uint8List _fetch(String artifact, String digest, [String? range]) {
  final args = [
    '-fsSL',
    '--retry',
    '2',
    if (range != null) ...['--range', range],
    '$_base/$artifact',
  ];
  final result = Process.runSync('curl', args, stdoutEncoding: null);
  if (result.exitCode != 0) {
    throw ProcessException('curl', args, result.stderr, result.exitCode);
  }
  final data = result.stdout as Uint8List;
  if (sha256.convert(data).toString() != digest) {
    throw StateError('Checksum mismatch for $artifact ${range ?? ''}');
  }
  return data;
}

String prepareRuntime({required bool hot}) {
  final parent = Directory('.dart_tool/flutter_zero').absolute
    ..createSync(recursive: true);
  final cache = '${parent.path}/$_engine${hot ? '-debug' : ''}';
  if (Directory(cache).existsSync()) return cache;
  print('Fetching Flutter Zero for Apple Silicon (about ${hot ? 47 : 19} MB)…');
  final tmp = parent.createTempSync('download-');
  try {
    final root = '${tmp.path}/tools';
    final zip = File('${tmp.path}/artifact.zip');
    void extract(
      String artifact,
      String digest, {
      String? to,
      List<String> files = const [],
    }) {
      zip.writeAsBytesSync(_fetch(artifact, digest));
      runTool('unzip', ['-oq', zip.path, ...files, '-d', to ?? root]);
    }

    // The darwin-x64 framework is universal. The snapshot tool is arm64.
    extract(
      'darwin-x64${hot ? '' : '-release'}/FlutterMacOS.framework.zip',
      hot
          ? '9109575227478b6c652163b848f1b42ccded51c13a66a6402de6091ec89991ff'
          : 'b7094c2520fa6ccf269f185bea668d778287f27cabbece39c186e64cbfbef9a5',
      to: tmp.path,
      files: ['FlutterMacOS.framework.zip'],
    );
    Directory(root).createSync();
    runTool('unzip', [
      '-oq',
      '${tmp.path}/FlutterMacOS.framework.zip',
      '-d',
      '$root/FlutterMacOS.framework',
    ]);
    if (hot) {
      extract(
        'darwin-arm64/artifacts.zip',
        '4e997148e91f7a472bf48cfc4f7f1c7850d3eec92655fdb4a644f01f0ac0e5cf',
        files: ['frontend_server_aot.dart.snapshot', '*snapshot.bin'],
      );
      extract(
        'flutter_patched_sdk.zip',
        '7c6f5d3ad37e6fcf92a78a12db8ea1bb7c3b419b1cc7bcaec2dd2551c7776d8e',
      );
    } else {
      extract(
        'darwin-arm64-release/artifacts.zip',
        '8a5235cc90818a264035fc6d89b1ca7738660a1b79410b7c0b8c474a8c7158b8',
      );
      extract(
        'flutter_patched_sdk_product.zip',
        'f1aaff372192a0f0e60d92582b374dcc26b54b86cab6951a253f79f50d76ac69',
      );
    }
    extract(
      'sky_engine.zip',
      '7af6f31a1ba399293786d11284dcaf0d2e400463fbe7e8e048dcb3c8c51bbd03',
      files: ['sky_engine/LICENSE'],
    );

    // The installed SDK may reject Zero's platform pragmas. Each range
    // starts immediately after the pinned zip member's local file header.
    void sdkMember(String name, String range, String digest) {
      final bytes = _fetch('dart-sdk-darwin-arm64.zip', digest, range);
      File(
        '$root/$name',
      ).writeAsBytesSync(ZLibDecoder(raw: true).convert(bytes));
    }

    sdkMember(
      'dartaotruntime',
      '2970-2109199',
      '3ec55b9e66bd79e299eb13942fec626143f5b84a1974eba4015ecf41f5618bd8',
    );
    if (!hot) {
      sdkMember(
        'gen_kernel_aot.dart.snapshot',
        '85151471-90498049',
        '523e410665fbac7689bad09175677a1b99f273dfda708e4b6e9a5230fc0cbe6b',
      );
    }
    runTool('chmod', ['755', '$root/dartaotruntime']);
    if (!Directory(cache).existsSync()) Directory(root).renameSync(cache);
    return cache;
  } finally {
    tmp.deleteSync(recursive: true);
  }
}
