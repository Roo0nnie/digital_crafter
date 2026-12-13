import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';

part 'auth_session.freezed.dart';

/// An authenticated session.
///
/// Deliberately carries no token. The credential lives in the cookie jar and
/// secure storage, both owned by the data layer; nothing above it needs the
/// token, so nothing above it can leak it.
@freezed
abstract class AuthSession with _$AuthSession {
  const factory AuthSession({required User user, DateTime? expiresAt}) =
      _AuthSession;
}
