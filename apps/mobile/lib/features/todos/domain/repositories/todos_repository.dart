import 'package:mobile/features/todos/domain/entities/todo.dart';

/// What the presentation layer may ask of todos.
///
/// Every method throws an `AppFailure` on failure and nothing else. Tests
/// override `todosRepositoryProvider` with a fake of this interface instead of
/// mocking HTTP.
abstract interface class TodosRepository {
  Future<List<Todo>> fetchAll();

  Future<Todo> create({required String title, bool completed = false});

  Future<Todo> update(int id, {String? title, bool? completed});

  Future<void> delete(int id);
}
