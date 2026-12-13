import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every user-facing string comes from `lib/l10n/app_en.arb` through
/// `context.l10n` (`.ruler/mobile-rules.md`, Localization).
///
/// Source-level, like the spacing guard: `Text('Save')` renders fine and only
/// reading the source catches it. The patterns are deliberately narrow (a
/// literal that starts with a letter, in the places text reaches the screen),
/// so they never fire on keys, routes or ids.
void main() {
  /// `Text('Save')`, `Text("Save")`, `Text('Hi $name')`.
  final literalText = RegExp(r'''\bText\(\s*['"][A-Za-z$]''');

  /// `title: 'Save'`, `labelText: "Email"` and the other named arguments
  /// widgets show to the user.
  final literalArgument = RegExp(
    r'''\b(?:title|subtitle|labelText|hintText|helperText|errorText|tooltip|message|description|label|semanticLabel|semanticsLabel|errorTitle|content):\s*['"][A-Za-z$]''',
  );

  List<File> sources() => Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.endsWith('.g.dart'))
      .where((f) => !f.path.endsWith('.freezed.dart'))
      // Generated from the ARB files.
      .where((f) => !f.path.replaceAll(r'\', '/').contains('lib/l10n/gen/'))
      .toList();

  bool flagged(String line) =>
      literalText.hasMatch(line) || literalArgument.hasMatch(line);

  test('the patterns catch what the rule forbids', () {
    expect(flagged("child: const Text('Save'),"), isTrue);
    expect(flagged('Text("Hello \$name")'), isTrue);
    expect(flagged("title: 'Settings',"), isTrue);
    expect(flagged("labelText: 'Email',"), isTrue);
    expect(flagged("tooltip: 'Show password',"), isTrue);

    expect(flagged('child: Text(l10n.save),'), isFalse);
    expect(flagged("title: Text(context.l10n.settings),"), isFalse);
    expect(flagged("Text(user?.email ?? '—')"), isFalse);
    expect(flagged("debugLabel: 'tour_1'"), isFalse);
    expect(flagged("channelKey: 'basic_channel',"), isFalse);
  });

  test('no screen or widget shows a hard-coded string', () {
    final offenders = <String>[];
    for (final file in sources()) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i].trimLeft();
        if (line.startsWith('//')) continue;
        if (flagged(line)) offenders.add('${file.path}:${i + 1}: $line');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'Move these strings to lib/l10n/app_en.arb and read them with '
          'context.l10n:\n${offenders.join('\n')}',
    );
  });
}
