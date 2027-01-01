import 'dart:convert';

import 'package:scene_formats_groom/groom.dart';
import 'package:test/test.dart';

const recipe = '''
{
  "format":"scene.groom","version":1,
  "grid":{"columns":4,"rows":3,"x":1,"z":-1,"width":2.4,"depth":2,"firstSeed":543},
  "profile":{"segments":4,"rootRadius":0.001,"tipRatio":0.02,"taperPower":1.1,
    "lean":0.12,"shortening":0.4,"colorA":[1,0.2,0.4],"colorB":[0,0.5,0.6]},
  "regions":[{"surface":"crinière","layers":2,"length":0.02,"loft":0.7,
    "clump":0.36,"guardFraction":0.07,"sheen":0.55,"transmission":0.23}]
}
''';

void main() {
  test('UTF-8 recipe round-trips every field without expanding the grid', () {
    final groom = readGroom(utf8.encode(recipe));
    expect(groom.count, 24);
    expect(groom.rootAt(23).seed, 566);
    expect(groom.regions.single.surface, 'crinière');
    expect(jsonDecode(utf8.decode(writeGroom(groom))), jsonDecode(recipe));
  });
  test('refuses malformed files, unknown versions and invalid values', () {
    for (final text in [
      '[]',
      '{}',
      '{',
      recipe.replaceFirst('scene.groom', 'scene.mesh'),
      recipe.replaceFirst('version":1', 'version":2'),
      recipe.replaceFirst('0.001', '-1'),
      recipe.replaceFirst('0.07', '1e999'),
      recipe.replaceFirst('0.55', 'null'),
      recipe.replaceFirst('1,0.2,0.4', '1,0.2'),
      recipe.replaceFirst('layers":2', 'layers":1.5'),
      recipe.replaceFirst('543', '4294967290'),
      recipe.replaceFirst('"regions":[', '"regions":[0,'),
    ]) {
      expect(
        () => readGroom(utf8.encode(text)),
        throwsFormatException,
        reason: text,
      );
    }
  });
}
