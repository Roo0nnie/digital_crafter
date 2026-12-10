import 'package:mobile/features/auth/domain/entities/auth_session.dart';

/// What the app may ask of authentication.
///
/// Sign-in, sign-up and sign-out throw an `AppFailure` on failure.
/// [deleteAccount] throws a [DeleteAccountException] instead, because its
/// dialog needs to explain *why* a delete was refused.
abstract interface class AuthRepository {
  /// The current session, or `null` when signed out or unreachable.
  Future<AuthSession?> getSession();

  Future<AuthSession?> signIn({
    required String email,
    required String password,
  });

  /// The new session, or `null` when the account was created but the server
  /// requires the email address to be verified before signing in.
  Future<AuthSession?> signUp({
    required String email,
    required String password,
    required String name,
  });

  /// Asks for a password-reset email. Resolves the same whether or not the
  /// address has an account, so the result never reveals one. Throws only a
  /// failure the user can act on: rate limited, or no connection.
  Future<void> requestPasswordReset({required String email});

  /// Sets a new password with the token from a reset link. A 4xx failure
  /// means the link is invalid, expired or already used.
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  });

  /// Confirms the email address with the token from a verification link. A
  /// 4xx failure means the link is invalid, expired or already used.
  Future<void> verifyEmail({required String token});

  /// Sends a new verification email. Like [requestPasswordReset], resolves
  /// the same whether or not the address exists or is already verified;
  /// throws when rate limited, offline, or the server cannot send mail.
  Future<void> resendVerificationEmail({required String email});

  /// Changes the signed-in user's password and signs out every other device.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Signs out and clears every stored credential on the device, even when
  /// the server call fails.
  Future<void> signOut();

  /// Permanently deletes the account, then clears the device. On refusal the
  /// device is left signed in, so the user can try again.
  Future<void> deleteAccount({required String password});
}

/// Why [AuthRepository.deleteAccount] refused.
enum DeleteAccountFailure {
  /// The password did not match the account's.
  invalidPassword,

  /// The account signs in through Google and has no password. Deletion for
  /// these relies on session freshness instead.
  noPasswordSet,

  /// The session is older than `freshAge`. The user must sign in again before
  /// a destructive action is allowed.
  reauthenticationRequired,

  /// `user.deleteUser.enabled` is off on the server, so the route does not
  /// exist. A misconfiguration, not a user error.
  notEnabled,

  /// Anything else, including transport failure.
  unknown,
}

/// Raised by [AuthRepository.deleteAccount], so the dialog can branch on
/// [failure] without reading HTTP details.
class DeleteAccountException implements Exception {
  const DeleteAccountException(this.failure);

  final DeleteAccountFailure failure;

  @override
  String toString() => 'DeleteAccountException(${failure.name})';
}
