import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Enforces the layer rules in `.ruler/mobile-rules.md` ("Feature Module
/// Pattern" → "Layer rules") by reading imports.
///
/// A template's structure erodes one convenient import at a time; this makes
/// each shortcut a failing test instead of a review comment.
void main() {
  final importPattern = RegExp(r"""^import\s+'([^']+)'""", multiLine: true);

  /// Every hand-written Dart file under [root], with its `package:` imports.
  Map<String, List<String>> importsUnder(String root) {
    final result = <String, List<String>>{};
    for (final file in Directory(root).listSync(recursive: true)) {
      if (file is! File) continue;
      final path = file.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') ||
          path.endsWith('.g.dart') ||
          path.endsWith('.freezed.dart')) {
        continue;
      }
      result[path] = importPattern
          .allMatches(file.readAsStringSync())
          .map((m) => m.group(1)!)
          .toList();
    }
    return result;
  }

  /// The feature a `lib/features/<name>/...` path or
  /// `package:mobile/features/<name>/...` import belongs to.
  String? featureOf(String pathOrImport) =>
      RegExp(r'features/([a-z_]+)/').firstMatch(pathOrImport)?.group(1);

  final files = importsUnder('lib');

  List<String> violations(bool Function(String file, String import) breaks) => [
    for (final MapEntry(key: file, value: imports) in files.entries)
      for (final import in imports)
        if (breaks(file, import)) '$file  →  $import',
  ];

  test('domain/ depends on nothing but other domain code', () {
    final found = violations(
      (file, import) =>
          file.contains('/domain/') &&
          (import.startsWith('package:flutter/') ||
              import.startsWith('package:dio/') ||
              import.startsWith('package:json_annotation/') ||
              import.contains('/data/') ||
              import.contains('/presentation/') ||
              import.contains('/services/')),
    );
    expect(found, isEmpty, reason: found.join('\n'));
  });

  test('data/ never imports presentation/', () {
    final found = violations(
      (file, import) =>
          file.contains('/data/') && import.contains('/presentation/'),
    );
    expect(found, isEmpty, reason: found.join('\n'));
  });

  test('presentation/ never touches DTOs, data sources or ApiService', () {
    final found = violations(
      (file, import) =>
          file.contains('/presentation/') &&
          (import.contains('/data/models/') ||
              import.contains('/data/datasources/') ||
              import.endsWith('services/api/api_service.dart')),
    );
    expect(found, isEmpty, reason: found.join('\n'));
  });

  test("a feature never reaches into another feature's data/", () {
    final found = violations((file, import) {
      final own = featureOf(file);
      final other = featureOf(import);
      return own != null &&
          other != null &&
          own != other &&
          import.contains('/data/') &&
          // A repository provider is how other features are meant to read.
          !import.contains('/data/repositories/');
    });
    expect(found, isEmpty, reason: found.join('\n'));
  });

  test('core/ and services/ do not depend on features, except navigation', () {
    final found = violations(
      (file, import) =>
          (file.startsWith('lib/core/') || file.startsWith('lib/services/')) &&
          !file.startsWith('lib/core/navigation/') &&
          import.startsWith('package:mobile/features/'),
    );
    expect(found, isEmpty, reason: found.join('\n'));
  });

  test('every feature has presentation/, and domain/ only with data/', () {
    for (final dir in Directory(
      'lib/features',
    ).listSync().whereType<Directory>()) {
      final name = dir.path.replaceAll(r'\', '/').split('/').last;
      bool has(String layer) => Directory('${dir.path}/$layer').existsSync();

      expect(has('presentation'), isTrue, reason: '$name has no presentation/');
      expect(
        has('domain'),
        has('data'),
        reason: '$name must have both domain/ and data/, or neither',
      );
    }
  });
}
