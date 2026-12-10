import 'package:mobile/core/constants/api_constants.dart';
import 'package:mobile/features/todos/data/models/todo_dto.dart';
import 'package:mobile/services/api/api_service.dart';

/// HTTP calls for the todos endpoints, and nothing else.
///
/// The endpoints live here, not in `ApiConstants`, so deleting the feature
/// folder removes them too. The oRPC contract returns the payload unwrapped:
/// `list` is a bare array and every other route a bare object (see
/// `todos.contract.ts`).
class TodosRemoteDataSource {
  const TodosRemoteDataSource(this._api);

  final ApiService _api;

  static String get _base => '${ApiConstants.versionedUrl}/example/todos';
  static String _byId(int id) => '$_base/$id';

  Future<List<TodoDto>> fetchAll() =>
      _api.get(_base, decode: (json) => Json.list(json, TodoDto.fromJson));

  Future<TodoDto> create({required String title, required bool completed}) =>
      _api.post(
        _base,
        body: {'title': title, 'completed': completed},
        decode: (json) => TodoDto.fromJson(Json.object(json)),
      );

  Future<TodoDto> update(int id, {String? title, bool? completed}) => _api.put(
    _byId(id),
    body: {'title': ?title, 'completed': ?completed},
    decode: (json) => TodoDto.fromJson(Json.object(json)),
  );

  Future<void> delete(int id) => _api.delete(_byId(id));
}
