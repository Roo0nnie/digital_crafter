import 'package:mobile/features/{{name.snakeCase()}}/data/repositories/{{name.snakeCase()}}_repository_impl.dart';
import 'package:mobile/features/{{name.snakeCase()}}/domain/entities/{{entity.snakeCase()}}.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part '{{name.snakeCase()}}_provider.g.dart';

/// The {{name.snakeCase()}} list the screen shows. Add mutations here as
/// methods that call the repository and then update `state` (see
/// `TodosList` for optimistic updates with rollback).
@riverpod
class {{name.pascalCase()}}List extends _${{name.pascalCase()}}List {
  @override
  Future<List<{{entity.pascalCase()}}>> build() =>
      ref.watch({{name.camelCase()}}RepositoryProvider).fetchAll();
}
