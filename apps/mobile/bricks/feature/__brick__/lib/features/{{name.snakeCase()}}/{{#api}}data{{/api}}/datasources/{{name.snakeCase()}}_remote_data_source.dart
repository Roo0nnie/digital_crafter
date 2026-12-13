import 'package:mobile/core/constants/api_constants.dart';
import 'package:mobile/features/{{name.snakeCase()}}/data/models/{{entity.snakeCase()}}_dto.dart';
import 'package:mobile/services/api/api_service.dart';

/// HTTP calls for the {{name.snakeCase()}} endpoints, and nothing else.
///
/// The endpoints live here, not in `ApiConstants`, so deleting the feature
/// folder removes them too. oRPC routes return the payload unwrapped: a list
/// route sends a bare array, every other route a bare object.
class {{name.pascalCase()}}RemoteDataSource {
  const {{name.pascalCase()}}RemoteDataSource(this._api);

  final ApiService _api;

  static String get _base =>
      '${ApiConstants.versionedUrl}/{{name.paramCase()}}';

  Future<List<{{entity.pascalCase()}}Dto>> fetchAll() => _api.get(
    _base,
    decode: (json) => Json.list(json, {{entity.pascalCase()}}Dto.fromJson),
  );

  Future<{{entity.pascalCase()}}Dto> fetchById(String id) => _api.get(
    '$_base/$id',
    decode: (json) => {{entity.pascalCase()}}Dto.fromJson(Json.object(json)),
  );
}
