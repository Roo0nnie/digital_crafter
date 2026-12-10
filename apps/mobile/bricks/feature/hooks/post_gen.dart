import 'dart:io';

import 'package:mason/mason.dart';

/// Formats what the brick wrote (line breaks depend on the feature's name
/// length, so the templates cannot be pre-formatted), then prints the steps
/// a generator cannot safely do for you.
Future<void> run(HookContext context) async {
  final name = (context.vars['name'] as String).snakeCase;
  final api = context.vars['api'] as bool;
  final dirs = ['lib/features/$name', 'test/features/$name'];

  final progress = context.logger.progress('Formatting $name');
  final result = await Process.run(
      'dart',
      [
        'format',
        ...dirs,
      ],
      runInShell: true);
  if (result.exitCode == 0) {
    progress.complete('Formatted $name');
  } else {
    progress.fail(
        'dart format failed; run it yourself: dart format ${dirs.join(' ')}');
  }

  final screen = '${name.pascalCase}Screen';
  context.logger
    ..info('')
    ..info(lightCyan.wrap('Next:'))
    ..info('  1. dart run build_runner build --delete-conflicting-outputs')
    ..info(
        '  2. Add a route for $screen in lib/core/navigation/app_router.dart');
  if (api) {
    context.logger
      ..info('  3. Match the entity and DTO fields, and the endpoint in')
      ..info(
          '     ${name}_remote_data_source.dart, to the contract in packages/contracts')
      ..info('  4. flutter analyze && flutter test test/features/$name');
  } else {
    context.logger.info('  3. flutter test test/features/$name');
  }
}
