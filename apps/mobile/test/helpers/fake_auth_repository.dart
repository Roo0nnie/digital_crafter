import 'package:mobile/features/auth/domain/entities/auth_session.dart';
import 'package:mobile/features/auth/domain/repositories/auth_repository.dart';

/// An [AuthRepository] with no HTTP and no storage. Override
/// `authRepositoryProvider` with it.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.session});

  /// What `getSession`, `signIn` and `signUp` return. `null` models both "no
  /// stored session" and "bad credentials".
  AuthSession? session;

  /// When set, `signOut` throws it — the backend-unreachable path.
  Object? signOutError;

  int signOutCalls = 0;

  /// When set, `deleteAccount` throws it — the refused-delete path.
  Object? deleteAccountError;

  int deleteAccountCalls = 0;

  /// When set, every password and verification call throws it.
  Object? flowError;

  /// Calls made to the password and verification methods, in order, by name.
  final calls = <String>[];

  @override
  Future<AuthSession?> getSession() async => session;

  @override
  Future<AuthSession?> signIn({
    required String email,
    required String password,
  }) async => session;

  @override
  Future<AuthSession?> signUp({
    required String email,
    required String password,
    required String name,
  }) async => session;

  @override
  Future<void> signOut() async {
    signOutCalls++;
    final error = signOutError;
    if (error != null) throw error;
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    deleteAccountCalls++;
    final error = deleteAccountError;
    if (error != null) throw error;
  }

  Future<void> _flow(String name) async {
    calls.add(name);
    final error = flowError;
    if (error != null) throw error;
  }

  @override
  Future<void> requestPasswordReset({required String email}) =>
      _flow('requestPasswordReset');

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) => _flow('resetPassword');

  @override
  Future<void> verifyEmail({required String token}) => _flow('verifyEmail');

  @override
  Future<void> resendVerificationEmail({required String email}) =>
      _flow('resendVerificationEmail');

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _flow('changePassword');
}
