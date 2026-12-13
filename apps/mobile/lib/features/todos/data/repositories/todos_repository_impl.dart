import 'package:mobile/features/todos/data/datasources/todos_remote_data_source.dart';
import 'package:mobile/features/todos/domain/entities/todo.dart';
import 'package:mobile/features/todos/domain/repositories/todos_repository.dart';
import 'package:mobile/services/api/api_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'todos_repository_impl.g.dart';

/// [TodosRepository] backed by the API. Converts DTOs to entities; failures
/// arrive from [ApiService] already typed, so there is nothing to catch here.
class TodosRepositoryImpl implements TodosRepository {
  const TodosRepositoryImpl(this._remote);

  final TodosRemoteDataSource _remote;

  @override
  Future<List<Todo>> fetchAll() async =>
      (await _remote.fetchAll()).map((dto) => dto.toEntity()).toList();

  @override
  Future<Todo> create({required String title, bool completed = false}) async =>
      (await _remote.create(title: title, completed: completed)).toEntity();

  @override
  Future<Todo> update(int id, {String? title, bool? completed}) async =>
      (await _remote.update(id, title: title, completed: completed)).toEntity();

  @override
  Future<void> delete(int id) => _remote.delete(id);
}

@riverpod
TodosRepository todosRepository(Ref ref) =>
    TodosRepositoryImpl(TodosRemoteDataSource(ref.watch(apiServiceProvider)));
