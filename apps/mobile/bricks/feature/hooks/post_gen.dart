import 'dart:convert';
import 'dart:io';

import 'package:mason/mason.dart';

/// Adds the feature's strings to the English ARB file and regenerates the
/// localizations, then formats what the brick wrote (line breaks depend on the
/// feature's name length, so the templates cannot be pre-formatted), and
/// prints the steps a generator cannot safely do for you.
Future<void> run(HookContext context) async {
  final name = (context.vars['name'] as String).snakeCase;
  final api = context.vars['api'] as bool;
  final dirs = ['lib/features/$name', 'test/features/$name'];

  _addStrings(context, name: name, api: api);
  await _step(context, 'Generating localizations', 'flutter', ['gen-l10n']);
  await _step(context, 'Formatting $name', 'dart', ['format', ...dirs]);

  final screen = '${name.pascalCase}Screen';
  context.logger
    ..info('')
    ..info(lightCyan.wrap('Next:'))
    ..info('  1. dart run build_runner build --delete-conflicting-outputs')
    ..info(
        '  2. Add a route for $screen in lib/core/navigation/app_router.dart')
    ..info('  3. Reword the ${name.camelCase}* strings in lib/l10n/app_en.arb,')
    ..info('     and add them to every other app_*.arb');
  if (api) {
    context.logger
      ..info('  4. Match the entity and DTO fields, and the endpoint in')
      ..info(
          '     ${name}_remote_data_source.dart, to the contract in packages/contracts')
      ..info('  5. flutter analyze && flutter test test/features/$name');
  } else {
    context.logger.info('  4. flutter test test/features/$name');
  }
}

/// Appends `<feature>Title` (and `<feature>Empty` for an API feature) to
/// lib/l10n/app_en.arb, which the generated screen reads.
///
/// Inserted as text before the closing brace, not re-encoded, so the rest of
/// the file keeps its layout. Keys that already exist are left alone.
void _addStrings(
  HookContext context, {
  required String name,
  required bool api,
}) {
  final file = File('lib/l10n/app_en.arb');
  if (!file.existsSync()) {
    context.logger.warn('lib/l10n/app_en.arb not found; add the strings by hand.');
    return;
  }
  final text = file.readAsStringSync();
  final existing = (jsonDecode(text) as Map<String, Object?>).keys.toSet();

  final key = name.camelCase;
  final title = name.sentenceCase;
  final entries = <String, String>{
    '${key}Title': title,
    if (api) '${key}Empty': 'Nothing here yet',
  };
  final descriptions = <String, String>{
    '${key}Title': 'App bar title of the $title screen.',
    '${key}Empty': 'Empty state of the $title list.',
  };

  final added = [
    for (final MapEntry(key: k, value: v) in entries.entries)
      if (!existing.contains(k))
        '  ${jsonEncode(k)}: ${jsonEncode(v)},\n'
            '  ${jsonEncode('@$k')}: {"description": ${jsonEncode(descriptions[k])}}',
  ];
  if (added.isEmpty) return;

  final end = text.lastIndexOf('}');
  final body = text.substring(0, end).trimRight();
  file.writeAsStringSync('$body,\n\n${added.join(',\n')}\n}\n');
  context.logger.info('Added ${added.length} string(s) to lib/l10n/app_en.arb');
}

Future<void> _step(
  HookContext context,
  String label,
  String command,
  List<String> args,
) async {
  final progress = context.logger.progress(label);
  final result = await Process.run(command, args, runInShell: true);
  if (result.exitCode == 0) {
    progress.complete(label);
  } else {
    progress.fail('$label failed; run it yourself: $command ${args.join(' ')}');
  }
}
