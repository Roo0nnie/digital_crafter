import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/features/todos/data/datasources/todos_remote_data_source.dart';
import 'package:mobile/features/todos/data/repositories/todos_repository_impl.dart';
import 'package:mobile/features/todos/domain/entities/todo.dart';
import 'package:mobile/features/todos/domain/repositories/todos_repository.dart';
import 'package:mobile/features/todos/presentation/providers/todos_provider.dart';
import 'package:mobile/services/api/api_service.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.body);

  final Object body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// A [TodosRepository] with no HTTP at all: the seam the domain interface
/// exists for.
class _FakeTodosRepository implements TodosRepository {
  _FakeTodosRepository({this.failWith});

  final AppFailure? failWith;
  final todos = [const Todo(id: 1, title: 'one')];

  @override
  Future<List<Todo>> fetchAll() async => [...todos];

  @override
  Future<Todo> create({required String title, bool completed = false}) async =>
      Todo(id: 2, title: title, completed: completed);

  @override
  Future<Todo> update(int id, {String? title, bool? completed}) async {
    if (failWith != null) throw failWith!;
    return todos.first.copyWith(completed: completed ?? false);
  }

  @override
  Future<void> delete(int id) async {
    if (failWith != null) throw failWith!;
  }
}

TodosRepositoryImpl _repositoryWith(_FakeAdapter adapter) =>
    TodosRepositoryImpl(
      TodosRemoteDataSource(
        ApiService(
          Dio(BaseOptions(baseUrl: 'https://api.test'))
            ..httpClientAdapter = adapter,
        ),
      ),
    );

void main() {
  group('TodosRepositoryImpl', () {
    test('decodes the bare array the contract returns into entities', () async {
      final repo = _repositoryWith(
        _FakeAdapter([
          {'id': 1, 'title': 'a', 'completed': true},
          {'id': 2, 'title': 'b'},
        ]),
      );

      final todos = await repo.fetchAll();

      expect(todos, const [
        Todo(id: 1, title: 'a', completed: true),
        Todo(id: 2, title: 'b'),
      ]);
    });

    test('update sends only the fields that changed', () async {
      final adapter = _FakeAdapter({'id': 1, 'title': 'a', 'completed': true});
      await _repositoryWith(adapter).update(1, completed: true);

      expect(adapter.lastRequest?.method, 'PUT');
      expect(adapter.lastRequest?.data, {'completed': true});
    });
  });

  group('TodosList with a fake repository', () {
    ProviderContainer containerWith(TodosRepository repo) {
      final container = ProviderContainer(
        overrides: [todosRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('a failed toggle rolls back and rethrows the typed failure', () async {
      final container = containerWith(
        _FakeTodosRepository(failWith: const ServerFailure(statusCode: 500)),
      );
      final todos = await container.read(todosListProvider.future);

      await expectLater(
        container.read(todosListProvider.notifier).toggleTodo(todos.first),
        throwsA(isA<ServerFailure>()),
      );
      expect(container.read(todosListProvider).value, todos);
    });

    test('a failed delete restores the item', () async {
      final container = containerWith(
        _FakeTodosRepository(failWith: const NetworkFailure()),
      );
      final todos = await container.read(todosListProvider.future);

      await expectLater(
        container.read(todosListProvider.notifier).deleteTodo(1),
        throwsA(isA<NetworkFailure>()),
      );
      expect(container.read(todosListProvider).value, todos);
    });
  });
}
