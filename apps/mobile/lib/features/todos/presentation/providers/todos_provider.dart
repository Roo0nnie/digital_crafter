import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:mobile/features/todos/domain/entities/todo.dart';
import 'package:mobile/features/todos/data/repositories/todos_repository_impl.dart';

part 'todos_provider.g.dart';

@riverpod
class TodosList extends _$TodosList {
  @override
  Future<List<Todo>> build() async {
    return ref.read(todosRepositoryProvider).fetchAll();
  }

  Future<void> createTodo({
    required String title,
    bool completed = false,
  }) async {
    final repo = ref.read(todosRepositoryProvider);
    final newTodo = await repo.create(title: title, completed: completed);

    final current = state.value ?? <Todo>[];
    state = AsyncData([...current, newTodo]);
  }

  Future<void> toggleTodo(Todo todo) async {
    final previousState = state;
    final todos = List<Todo>.from(state.value ?? <Todo>[]);
    final index = todos.indexWhere((t) => t.id == todo.id);
    if (index == -1) return;

    // Optimistic update
    todos[index] = todo.copyWith(completed: !todo.completed);
    state = AsyncData(todos);

    try {
      await ref
          .read(todosRepositoryProvider)
          .update(todo.id, completed: !todo.completed);
    } catch (e) {
      // Rollback on failure
      state = previousState;
      rethrow;
    }
  }

  Future<void> updateTodo(int id, {String? title, bool? completed}) async {
    final repo = ref.read(todosRepositoryProvider);
    final updated = await repo.update(id, title: title, completed: completed);

    final todos = List<Todo>.from(state.value ?? <Todo>[]);
    final index = todos.indexWhere((t) => t.id == id);
    if (index != -1) {
      todos[index] = updated;
      state = AsyncData(todos);
    }
  }

  Future<void> deleteTodo(int id) async {
    final previousState = state;
    final todos = List<Todo>.from(state.value ?? <Todo>[]);

    // Optimistic removal
    todos.removeWhere((t) => t.id == id);
    state = AsyncData(todos);

    try {
      await ref.read(todosRepositoryProvider).delete(id);
    } catch (e) {
      // Rollback on failure
      state = previousState;
      rethrow;
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(todosRepositoryProvider).fetchAll(),
    );
  }
}
