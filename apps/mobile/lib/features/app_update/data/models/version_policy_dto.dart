import 'package:mobile/features/app_update/domain/entities/app_version.dart';
import 'package:mobile/features/app_update/domain/entities/version_policy.dart';
import 'package:mobile/services/api/api_service.dart';

/// One platform's entry in `GET /v1/mobile/version-policy`
/// (`mobile.schema.ts`): `{minimumVersion, latestVersion, storeUrl}`, each a
/// string or null.
class PlatformPolicyDto {
  const PlatformPolicyDto({
    this.minimumVersion,
    this.latestVersion,
    this.storeUrl,
  });

  factory PlatformPolicyDto.fromJson(Map<String, dynamic> json) =>
      PlatformPolicyDto(
        minimumVersion: json['minimumVersion'] as String?,
        latestVersion: json['latestVersion'] as String?,
        storeUrl: json['storeUrl'] as String?,
      );

  final String? minimumVersion;
  final String? latestVersion;
  final String? storeUrl;

  /// A version the app cannot parse is treated as unset rather than failing
  /// the check: the backend validates the form, so this is a safety net.
  VersionPolicy toEntity() => VersionPolicy(
    minimumVersion: AppVersion.tryParse(minimumVersion),
    latestVersion: AppVersion.tryParse(latestVersion),
    storeUrl: storeUrl,
  );
}

/// The whole response: one [PlatformPolicyDto] per store.
class VersionPolicyDto {
  const VersionPolicyDto({required this.android, required this.ios});

  factory VersionPolicyDto.fromJson(Map<String, dynamic> json) =>
      VersionPolicyDto(
        android: PlatformPolicyDto.fromJson(Json.object(json['android'])),
        ios: PlatformPolicyDto.fromJson(Json.object(json['ios'])),
      );

  final PlatformPolicyDto android;
  final PlatformPolicyDto ios;
}
