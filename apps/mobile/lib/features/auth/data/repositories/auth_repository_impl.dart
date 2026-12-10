import 'package:cookie_jar/cookie_jar.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:mobile/features/auth/domain/entities/auth_session.dart';
import 'package:mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:mobile/services/api/api_client.dart';
import 'package:mobile/services/storage/secure_storage_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_repository_impl.g.dart';

/// [AuthRepository] backed by Better Auth.
///
/// Owns every credential on the device: the session token in secure storage
/// and the cookie jar the Dio client writes to. The data source only talks
/// HTTP.
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote, this._storage, this._cookieJar);

  final AuthRemoteDataSource _remote;
  final SecureStorageService _storage;
  final PersistCookieJar _cookieJar;

  @override
  Future<AuthSession?> signIn({
    required String email,
    required String password,
  }) async {
    final dto = await _remote.signIn(email: email, password: password);
    if (dto == null) return null;
    await _storage.setSessionToken(dto.session.token);
    return dto.toEntity();
  }

  @override
  Future<AuthSession?> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    final dto = await _remote.signUp(
      email: email,
      password: password,
      name: name,
    );
    if (dto == null) return null;
    await _storage.setSessionToken(dto.session.token);
    return dto.toEntity();
  }

  /// A failed check reads as signed out, so a launch without a network lands
  /// on /login instead of an error screen.
  @override
  Future<AuthSession?> getSession() async {
    try {
      return (await _remote.getSession())?.toEntity();
    } on AppFailure {
      return null;
    }
  }

  /// The cookie jar used to be unreachable from here, so sign-out cleared
  /// secure storage while the session cookie stayed on disk — the next launch
  /// resumed the session. The purge runs in `finally` so a failed network
  /// sign-out still clears the device.
  @override
  Future<void> signOut() async {
    try {
      await _remote.signOut();
    } finally {
      await _clearDevice();
    }
  }

  /// Required by App Store Review Guideline 5.1.1(v): an app that offers
  /// account creation must let the account be deleted from inside the app.
  ///
  /// The device is cleared only on success, and deliberately NOT in a
  /// `finally` like [signOut]. Sign-out must always succeed on the device;
  /// a refused delete — a mistyped password, a session too old — has to leave
  /// the user signed in and able to try again. Purging in `finally` would sign
  /// them out of an account that still exists and still holds their data.
  @override
  Future<void> deleteAccount({required String password}) async {
    try {
      await _remote.deleteAccount(password: password);
    } on AppFailure catch (failure) {
      throw DeleteAccountException(_classifyDeleteFailure(failure));
    }
    await _clearDevice();
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    try {
      await _remote.requestPasswordReset(email: email);
    } on AppFailure catch (failure) {
      // Anti-enumeration, as on the web: only failures that say nothing about
      // the address reach the user. The server already swallows its own mail
      // errors for this route.
      if (_isActionable(failure)) rethrow;
    }
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) => _remote.resetPassword(token: token, newPassword: newPassword);

  @override
  Future<void> verifyEmail({required String token}) =>
      _remote.verifyEmail(token: token);

  @override
  Future<void> resendVerificationEmail({required String email}) async {
    try {
      await _remote.sendVerificationEmail(email: email);
    } on AppFailure catch (failure) {
      // Same rule as the reset request, plus a server error: a user waiting
      // on an email that cannot be sent should hear about it. The web client
      // makes the same exception.
      if (_isActionable(failure) || failure is ServerFailure) rethrow;
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = await _remote.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    // Revoking the other sessions rotates this one too. The cookie jar has
    // the new cookie already; keep the stored token in step with it.
    if (token != null) await _storage.setSessionToken(token);
  }

  /// Failures that reveal nothing about an account: the request was refused
  /// for its rate, or never reached the server.
  static bool _isActionable(AppFailure failure) =>
      failure is RateLimitedFailure ||
      failure is NetworkFailure ||
      failure is TimeoutFailure;

  Future<void> _clearDevice() async {
    await _cookieJar.deleteAll();
    await _storage.deleteSessionToken();
    await _storage.deleteCookie();
  }

  DeleteAccountFailure _classifyDeleteFailure(AppFailure failure) {
    // The route is absent unless the server opted in. Worth its own reason:
    // it is a deployment fault, not anything the user did wrong.
    if (failure is NotFoundFailure) return DeleteAccountFailure.notEnabled;

    return switch (failure.code) {
      'INVALID_PASSWORD' => DeleteAccountFailure.invalidPassword,
      // The account was created through Google and has no password. Better
      // Auth falls back to session freshness for these.
      'CREDENTIAL_ACCOUNT_NOT_FOUND' => DeleteAccountFailure.noPasswordSet,
      // A passwordless delete on a session older than `freshAge`.
      'SESSION_EXPIRED' => DeleteAccountFailure.reauthenticationRequired,
      _ => DeleteAccountFailure.unknown,
    };
  }
}

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) => AuthRepositoryImpl(
  AuthRemoteDataSource(ref.watch(dioProvider)),
  ref.watch(secureStorageProvider),
  ref.watch(cookieJarProvider),
);
