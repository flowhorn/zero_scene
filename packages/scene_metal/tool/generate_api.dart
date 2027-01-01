import 'dart:io';

import 'src/facade.dart';
import 'src/swift_names.dart';

Future<void> main(List<String> args) async {
  if (args.isNotEmpty && !(args.length == 1 && args.single == '--check')) {
    throw ArgumentError('Usage: dart run tool/generate_api.dart [--check]');
  }
  await generateApi(check: args.isNotEmpty);
}

Future<void> generateApi({bool check = false}) async {
  final swift = await SwiftNames.extract();
  final facade = Facade(
    swift,
    File('lib/src/metal/generated/metal.g.dart').readAsStringSync(),
  );
  final output = File('lib/src/metal/generated/api.g.dart');
  final temp = Directory('.dart_tool').createTempSync('metal_api_');
  try {
    final candidate = File('${temp.path}/api.g.dart')
      ..writeAsStringSync(facade.generate());
    final result = await Process.run(Platform.resolvedExecutable, [
      'format',
      '--page-width=100',
      candidate.path,
    ]);
    if (result.exitCode != 0) throw StateError(result.stderr.toString());
    final source = candidate.readAsStringSync();
    if (check) {
      if (!output.existsSync() || output.readAsStringSync() != source) {
        throw StateError(
          'Swift bindings differ. Run dart run tool/generate_api.dart.',
        );
      }
    } else {
      output.writeAsStringSync(source);
    }
  } finally {
    temp.deleteSync(recursive: true);
  }
  print(
    '${facade.objects.length} Metal object types, ${facade.methodCount} members, '
    '${facade.caseCount} constants and ${facade.descriptorCount} descriptor constructors.',
  );
  final adapters = File('.dart_tool/metal_adapters.tsv')
    ..writeAsStringSync(facade.report);
  print(
    '${facade.adapters.length} additional selectors accounted for in ${adapters.path}.',
  );
  final report = File('.dart_tool/metal_unmatched.txt');
  report.writeAsStringSync((facade.unmatched..sort()).join('\n'));
  print('${facade.unmatched.length} unresolved selectors in ${report.path}.');
  if (check && facade.unmatched.isNotEmpty) {
    throw StateError('Review unresolved selectors.');
  }
}
