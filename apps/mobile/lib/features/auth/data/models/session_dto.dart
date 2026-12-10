import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mobile/features/auth/data/models/user_dto.dart';
import 'package:mobile/features/auth/domain/entities/auth_session.dart';

part 'session_dto.freezed.dart';
part 'session_dto.g.dart';

/// The session object Better Auth's `get-session` nests under `"session"`.
@freezed
abstract class SessionDataDto with _$SessionDataDto {
  const factory SessionDataDto({
    String? id,
    required String token,
    String? userId,
    DateTime? expiresAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _SessionDataDto;

  factory SessionDataDto.fromJson(Map<String, dynamic> json) =>
      _$SessionDataDtoFromJson(json);
}

/// Both Better Auth response shapes, normalised.
///
/// **Sign-in / Sign-up** returns:
/// ```json
/// { "token": "...", "redirect": false, "user": { ... } }
/// ```
///
/// **Get-session** returns:
/// ```json
/// { "session": { "token": "...", ... }, "user": { ... } }
/// ```
///
/// [fromAuthResponse] folds both into one shape, so the data layer always sees
/// `session.token` and `user`. [toEntity] drops the token on the way out.
@freezed
abstract class SessionDto with _$SessionDto {
  const SessionDto._();

  const factory SessionDto({
    required SessionDataDto session,
    required UserDto user,
  }) = _SessionDto;

  /// Parses both Better Auth response shapes into one model.
  factory SessionDto.fromAuthResponse(Map<String, dynamic> json) {
    final user = UserDto.fromJson(json['user'] as Map<String, dynamic>);

    // get-session format: { "session": { ... }, "user": { ... } }
    if (json['session'] is Map<String, dynamic>) {
      final session = SessionDataDto.fromJson(
        json['session'] as Map<String, dynamic>,
      );
      return SessionDto(session: session, user: user);
    }

    // sign-in / sign-up format: { "token": "...", "user": { ... } }
    final token = json['token'] as String;
    return SessionDto(
      session: SessionDataDto(token: token),
      user: user,
    );
  }

  factory SessionDto.fromJson(Map<String, dynamic> json) =>
      _$SessionDtoFromJson(json);

  AuthSession toEntity() =>
      AuthSession(user: user.toEntity(), expiresAt: session.expiresAt);
}
