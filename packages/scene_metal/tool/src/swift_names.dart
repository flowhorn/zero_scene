import 'dart:convert';
import 'dart:io';

import 'sdk_overlays.dart';

typedef Json = Map<String, dynamic>;

/// One Swift spelling of a Clang symbol, including the labels of its arguments.
class SwiftName {
  SwiftName(this.spelling, this.parameters, this.result);

  final String spelling;
  final List<String> parameters;
  final String result;

  String get base => spelling.split('(').first;
  List<String> get labels =>
      RegExp(r'(\w+):').allMatches(spelling).map((m) => m[1]!).toList();
}

/// Index Apple's imported names by the original Clang identifiers. Swift-only
/// overlays and synthesized async overloads cannot be called via Objective-C.
class SwiftNames {
  final SdkOverlays sdk;
  final cases = <String, String>{};
  final _members = <(String, String, String), SwiftName>{};

  static Future<SwiftNames> extract() async {
    Future<String> xcrun(List<String> args) async {
      final result = await Process.run('xcrun', args);
      if (result.exitCode != 0) throw StateError(result.stderr.toString());
      return result.stdout.toString().trim();
    }

    final sdk = await xcrun(['--sdk', 'macosx', '--show-sdk-path']);
    final version = await xcrun(['--sdk', 'macosx', '--show-sdk-version']);
    final dir = Directory.systemTemp.createTempSync('scene_metal_symbols_');
    try {
      final symbols = <Json>[];
      for (final module in ['Metal', 'QuartzCore']) {
        await xcrun([
          'swift-symbolgraph-extract',
          '-module-name',
          module,
          '-sdk',
          sdk,
          '-target',
          'arm64-apple-macosx$version',
          '-skip-synthesized-members',
          '-output-dir',
          dir.path,
        ]);
        final graph =
            jsonDecode(
                  File('${dir.path}/$module.symbols.json').readAsStringSync(),
                )
                as Json;
        symbols.addAll((graph['symbols'] as List).cast<Json>());
      }
      final names = SwiftNames.fromSymbols(
        symbols,
        sdk: SdkOverlays.fromSdk(sdk),
      );
      if (names._members.isEmpty || names.cases.isEmpty) {
        throw StateError(
          'No Metal symbols found in the Swift graph for macOS $version.',
        );
      }
      return names;
    } finally {
      dir.deleteSync(recursive: true);
    }
  }

  SwiftNames.fromSymbols(Iterable<Json> symbols, {SdkOverlays? sdk})
    : sdk = sdk ?? SdkOverlays.empty() {
    final member = RegExp(
      r'^c:objc\((?:pl|cs)\)((?:MTL|CAMetal)\w+)\((im|cm|py|cpy)\)(.+)$',
    );
    final constant = RegExp(r'^c:@E@MTL\w+@(MTL\w+)$');
    for (final symbol in symbols) {
      final usr = symbol['identifier']['precise'] as String;
      final spelling = symbol['pathComponents'].last as String;
      final value = constant.firstMatch(usr);
      if (value != null) {
        cases[value[1]!] = spelling;
        continue;
      }
      final match = member.firstMatch(usr);
      if (match == null) continue;
      final fragments = symbol['declarationFragments'] as List? ?? [];
      if (fragments.any((f) => f['spelling'] == 'async')) continue;
      final signature = symbol['functionSignature'] as Json?;
      final parameters = signature?['parameters'] as List? ?? [];
      final swift = SwiftName(spelling, [
        for (final param in parameters) _type(param['declarationFragments']),
      ], _type(signature?['returns'] ?? fragments));
      final owner = match[1]!, kind = match[2]!, selector = match[3]!;
      final key = (owner, kind, selector);
      // The async spelling has no completion handler parameter. Prefer the
      // complete callback signature regardless of symbol graph ordering.
      if ((_members[key]?.labels.length ?? -1) > swift.labels.length) continue;
      _members[key] = swift;
      if (kind == 'py' || kind == 'cpy') {
        _members[(owner, kind, spelling)] = swift;
        _members[(owner, kind, 'set${capitalize(selector)}:')] = swift;
      }
    }
  }

  static String _type(List? fragments) {
    for (final fragment in fragments ?? []) {
      if (fragment['kind'] == 'typeIdentifier') {
        return fragment['spelling'] as String;
      }
    }
    return '';
  }

  SwiftName? lookup(String owner, String selector, {bool isStatic = false}) =>
      _members[(owner, isStatic ? 'cm' : 'im', selector)] ??
      _members[(owner, isStatic ? 'cpy' : 'py', selector)];
}

String capitalize(String name) => name[0].toUpperCase() + name.substring(1);
