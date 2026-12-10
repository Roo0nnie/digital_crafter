import 'package:mobile/features/{{name.snakeCase()}}/domain/entities/{{entity.snakeCase()}}.dart';

/// What the presentation layer may ask of {{name.snakeCase()}}.
///
/// Every method throws an `AppFailure` on failure and nothing else. Tests
/// override `{{name.camelCase()}}RepositoryProvider` with a fake of this
/// interface instead of mocking HTTP.
abstract interface class {{name.pascalCase()}}Repository {
  Future<List<{{entity.pascalCase()}}>> fetchAll();

  Future<{{entity.pascalCase()}}> fetchById(String id);
}
