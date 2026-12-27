import 'dart:convert';
import 'dart:io';

import 'package:brand_kit/src/document.dart';

const _usage = '''
Checks a brand file. Exits with 1 when something is wrong.

  dart run brand_kit <file.json> [--strict]

  --strict   Treat warnings as errors.

Run it from the root of your app, so that logo paths can be checked too.''';

void main(List<String> args) {
  final strict = args.contains('--strict');
  final files = args.where((a) => !a.startsWith('-')).toList();
  if (files.length != 1 || args.contains('--help') || args.contains('-h')) {
    stdout.writeln(_usage);
    exitCode = args.contains('--help') || args.contains('-h') ? 0 : 64;
    return;
  }

  final Object? json;
  try {
    json = jsonDecode(File(files.single).readAsStringSync());
  } on FileSystemException catch (e) {
    stderr.writeln('${files.single}: ${e.osError?.message ?? e.message}');
    exitCode = 66;
    return;
  } on FormatException catch (e) {
    stderr.writeln('${files.single}: not valid JSON: ${e.message}');
    exitCode = 1;
    return;
  }

  final doc = BrandDocument.resolve(json);
  final issues = [...doc.issues];
  doc.brands.forEach((id, brand) {
    if (brand['logos'] case final Json logos) {
      logos.forEach((name, value) {
        final paths = value is Json ? value.values : [value];
        for (final path in paths.whereType<String>()) {
          final hosted =
              path.startsWith('https://') || path.startsWith('packages/');
          if (!hosted && !File(path).existsSync()) {
            issues.add(
              BrandIssue.error('brands.$id.logos.$name', 'no file at $path'),
            );
          }
        }
      });
    }
  });

  issues.forEach(stdout.writeln);
  final errors = issues.where((i) => i.isError).length;
  final warnings = issues.length - errors;
  stdout.writeln(
    '${doc.brands.length} brands (${doc.brands.keys.join(', ')}), '
    '${doc.features.length} features, $errors errors, $warnings warnings.',
  );
  if (errors > 0 || (strict && warnings > 0)) exitCode = 1;
}
