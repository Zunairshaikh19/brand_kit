import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('brand_kit'));
  tearDown(() => dir.deleteSync(recursive: true));

  final flutterRoot = Platform.environment['FLUTTER_ROOT'];

  Future<ProcessResult> check(String json, [List<String> flags = const []]) {
    final file = File('${dir.path}/brands.json')..writeAsStringSync(json);
    return Process.run('$flutterRoot/bin/dart', [
      'run',
      'bin/brand_kit.dart',
      file.path,
      ...flags,
    ]);
  }

  const good = '{"brands":{"a":{"name":"A","colors":{"primary":"#000"}}}}';

  test('passes a good file', () async {
    final r = await check(good);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    expect(r.stdout, contains('0 errors, 0 warnings'));
  });

  test('finds missing logo files', () async {
    final r = await check(
      good.replaceFirst('"name"', '"logos":{"full":"no.png"},"name"'),
    );
    expect(r.exitCode, 1);
    expect(r.stdout, contains('brands.a.logos.full: no file at no.png'));
  });

  test('--strict fails on warnings', () async {
    final json = good.replaceFirst('"name"', '"tagine":"x","name"');
    expect((await check(json)).exitCode, 0);
    expect((await check(json, ['--strict'])).exitCode, 1);
  });
}
