import 'package:mobile/core/constants/api_constants.dart';
import 'package:mobile/features/app_update/data/models/version_policy_dto.dart';
import 'package:mobile/services/api/api_service.dart';

/// The version-policy endpoint. Public: it is asked before sign-in.
class AppUpdateRemoteDataSource {
  const AppUpdateRemoteDataSource(this._api);

  final ApiService _api;

  static String get _url =>
      '${ApiConstants.versionedUrl}/mobile/version-policy';

  Future<VersionPolicyDto> fetchPolicy() => _api.get(
    _url,
    decode: (json) => VersionPolicyDto.fromJson(Json.object(json)),
  );
}
