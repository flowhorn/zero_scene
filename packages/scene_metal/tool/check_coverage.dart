import 'dart:io';

/// Compare public names and owner/selector pairs, not ABI or runtime behavior.
Future<void> main() async {
  Future<String> declarations(String prefix) async {
    final clang = await Process.run('xcrun', [
      'clang',
      '-x',
      'objective-c',
      '-fobjc-arc',
      '-fsyntax-only',
      '-Xclang',
      '-ast-dump',
      '-Xclang',
      '-ast-dump-filter',
      '-Xclang',
      prefix,
      'native/metal_bindings.h',
    ]);
    if (clang.exitCode != 0) throw StateError(clang.stderr.toString());

    return clang.stdout as String;
  }

  final expected = <String, Set<String>>{
    for (final kind in [
      'ObjCInterface',
      'ObjCProtocol',
      'Enum',
      'Record',
      'Typedef',
      'Function',
      'Var',
      'Selector',
    ])
      kind: <String>{},
  };
  final declaration = RegExp(
    r'^Dumping ((?:MTL|CAMetal|CAFrameRateRange)\w*):\n(\w+)Decl ',
    multiLine: true,
  );
  final method = RegExp(
    r"^[|`]-ObjCMethodDecl .*? [+-] ([\w:]+) '",
    multiLine: true,
  );
  for (final prefix in ['MTL', 'CAMetal', 'CAFrameRateRange']) {
    final ast = await declarations(prefix);
    for (final block in ast.split('\n\n')) {
      final match = declaration.firstMatch(block);
      if (match == null) continue;
      final name = match[1]!;
      final kind = match[2]!;
      // Forward declarations in MTLDevice.h have no members or base type.
      if (kind.startsWith('ObjC') &&
          !block.contains('\n|-') &&
          !block.contains('\n`-')) {
        continue;
      }
      expected[kind]?.add(name);
      for (final selector in method.allMatches(block)) {
        expected['Selector']!.add('$name.${selector[1]}');
      }
    }
  }

  final bindings = File(
    'lib/src/metal/generated/metal.g.dart',
  ).readAsStringSync();
  final source =
      '$bindings\n${File("lib/src/metal/raw.dart").readAsStringSync()}';
  final names = RegExp(
    r'\b(?:MTL|CAMetal|CAFrameRateRange)\w*',
  ).allMatches(source).map((m) => m[0]!).toSet();
  final selectors = <String>{};
  final extension = RegExp(
    r'^extension (?:type )?((?:MTL|CAMetal)\w+)(?:\.|\$Methods\b)',
  );
  // ffigen records the original selector above each instance or static member.
  final selector = RegExp(r'^  /// ([\w:]+)$');
  String? owner;
  for (final line in bindings.split('\n')) {
    if (line.startsWith('extension ')) owner = extension.firstMatch(line)?[1];
    if (line == '}') owner = null;
    if (owner == null) continue;
    final match = selector.firstMatch(line);
    if (match != null) selectors.add('$owner.${match[1]}');
  }

  for (final entry in expected.entries) {
    final total = entry.value.length;
    if (total == 0) throw StateError('No ${entry.key} declarations parsed.');
    final missing = entry.value.difference(
      entry.key == 'Selector' ? selectors : names,
    );
    print('${entry.key}: ${total - missing.length}/$total');
    if (missing.isNotEmpty) {
      stderr.writeln('Missing: ${missing.join(", ")}');
      exitCode = 1;
    }
  }
}
