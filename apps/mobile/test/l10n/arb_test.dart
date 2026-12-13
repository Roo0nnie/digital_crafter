import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps the string files honest.
///
/// - Every locale has exactly the template's keys, with the same
///   placeholders, so a translation can neither miss a string nor break one.
/// - Every key is used somewhere in lib, so removed screens do not leave
///   strings behind for translators to keep paying for.
///
/// gen-l10n itself requires a description per key (l10n.yaml).
void main() {
  Map<String, Object?> read(File f) =>
      jsonDecode(f.readAsStringSync()) as Map<String, Object?>;

  final dir = Directory('lib/l10n');
  final template = read(File('lib/l10n/app_en.arb'));
  final keys = template.keys.where((k) => !k.startsWith('@')).toSet();

  Set<String> placeholders(Map<String, Object?> arb, String key) {
    final meta = arb['@$key'];
    if (meta is! Map<String, Object?>) return {};
    final p = meta['placeholders'];
    return p is Map<String, Object?> ? p.keys.toSet() : {};
  }

  test('every locale matches the English template', () {
    final locales = dir
        .listSync()
        .whereType<File>()
        .where((f) => RegExp(r'app_[a-zA-Z_]+\.arb$').hasMatch(f.path))
        .where((f) => !f.path.endsWith('app_en.arb'));

    for (final file in locales) {
      final arb = read(file);
      final own = arb.keys.where((k) => !k.startsWith('@')).toSet();
      expect(
        keys.difference(own),
        isEmpty,
        reason: '${file.path} is missing strings',
      );
      expect(
        own.difference(keys),
        isEmpty,
        reason: '${file.path} has strings English does not',
      );
      for (final key in keys) {
        // A placeholder used in the translation must exist in English.
        final value = arb[key];
        if (value is! String) continue;
        final used = RegExp(r'\{(\w+)').allMatches(value).map((m) => m[1]!);
        expect(
          placeholders(template, key).containsAll(used.toSet()),
          isTrue,
          reason: '${file.path}: $key uses a placeholder English lacks',
        );
      }
    }
  });

  test('every string is used', () {
    final source = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.replaceAll(r'\', '/').contains('lib/l10n/gen/'))
        .map((f) => f.readAsStringSync())
        .join('\n');

    // A whole-word match: `l10n.signOut`, or a bare `failureNetwork` inside
    // an extension on AppLocalizations.
    final unused = keys
        .where((k) => !RegExp('\\b$k\\b').hasMatch(source))
        .toList();
    expect(unused, isEmpty, reason: 'Remove these keys from app_en.arb');
  });
}
