import 'package:mobile/features/{{name.snakeCase()}}/data/datasources/{{name.snakeCase()}}_remote_data_source.dart';
import 'package:mobile/features/{{name.snakeCase()}}/domain/entities/{{entity.snakeCase()}}.dart';
import 'package:mobile/features/{{name.snakeCase()}}/domain/repositories/{{name.snakeCase()}}_repository.dart';
import 'package:mobile/services/api/api_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part '{{name.snakeCase()}}_repository_impl.g.dart';

/// [{{name.pascalCase()}}Repository] backed by the API. Converts DTOs to
/// entities; failures arrive from [ApiService] already typed, so there is
/// nothing to catch here.
class {{name.pascalCase()}}RepositoryImpl implements {{name.pascalCase()}}Repository {
  const {{name.pascalCase()}}RepositoryImpl(this._remote);

  final {{name.pascalCase()}}RemoteDataSource _remote;

  @override
  Future<List<{{entity.pascalCase()}}>> fetchAll() async =>
      (await _remote.fetchAll()).map((dto) => dto.toEntity()).toList();

  @override
  Future<{{entity.pascalCase()}}> fetchById(String id) async =>
      (await _remote.fetchById(id)).toEntity();
}

@riverpod
{{name.pascalCase()}}Repository {{name.camelCase()}}Repository(Ref ref) =>
    {{name.pascalCase()}}RepositoryImpl(
      {{name.pascalCase()}}RemoteDataSource(ref.watch(apiServiceProvider)),
    );
