@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test('dependencies in a custom pub cache are not project code', () async {
    final temp = Directory.systemTemp.createTempSync('jaspr_anatomy');
    addTearDown(() => temp.deleteSync(recursive: true));
    File write(String path, String content) => File(p.join(temp.path, path))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
    write('cache/hosted/pub.dev/hosted-1.0.0/lib/hosted.dart', 'class Hosted {}');
    write('local/lib/local.dart', 'class Local {}');
    final script = write('main.dart', '''
import 'package:hosted/hosted.dart';
import 'package:jaspr_anatomy/src/server/type_registry.dart';
import 'package:local/local.dart';

void main() {
  final registry = TypeRegistry();
  print([for (final type in [Hosted, Local]) registry.lookup(type).origin.name].join(' '));
}
''');

    // The real packages, plus two made up ones, with the pub cache elsewhere.
    final configUri = (await Isolate.packageConfig)!;
    final config = jsonDecode(File.fromUri(configUri).readAsStringSync()) as Map<String, Object?>;
    final packages = (config['packages']! as List<Object?>).cast<Map<String, Object?>>();
    final packageConfig = write(
      'package_config.json',
      jsonEncode({
        'configVersion': 2,
        'packages': [
          for (final package in packages)
            {...package, 'rootUri': configUri.resolve(package['rootUri']! as String).toString()},
          for (final (name, path) in [('hosted', 'cache/hosted/pub.dev/hosted-1.0.0'), ('local', 'local')])
            {'name': name, 'rootUri': p.toUri(p.join(temp.path, path)).toString(), 'packageUri': 'lib/'},
        ],
        'pubCache': p.toUri(p.join(temp.path, 'cache')).toString(),
      }),
    );

    final result = await Process.run(Platform.resolvedExecutable, ['--packages=${packageConfig.path}', script.path]);
    expect(result.stderr, isEmpty);
    expect((result.stdout as String).trim(), 'package project');
  });
}
