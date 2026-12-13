import 'package:mobile/l10n/l10n.dart';

/// Client-side auth field rules. Messages come in the user's language:
/// `validator: (v) => AuthValidation.password(context.l10n, v)`.
///
/// The login and register forms enforced a 6-character password minimum while
/// the server requires 8 (`register.schema.ts`). A user could satisfy the form
/// and still be rejected, with the mismatch surfacing as a server error rather
/// than inline validation.
///
/// Kept in one place so the two screens cannot drift from each other again.
/// The server remains the authority; this only stops the form accepting input
/// the server will certainly refuse.
class AuthValidation {
  AuthValidation._();

  /// Must match `passwordMinLength` in the backend register schema.
  static const int passwordMinLength = 8;

  /// Inline error for a password field, or null when acceptable.
  static String? password(AppLocalizations l10n, String? value) {
    if (value == null || value.isEmpty) return l10n.validationPasswordRequired;
    if (value.length < passwordMinLength) {
      return l10n.validationPasswordTooShort(passwordMinLength);
    }
    return null;
  }

  /// Inline error for an email field, or null when acceptable.
  static String? email(AppLocalizations l10n, String? value) {
    if (value == null || value.trim().isEmpty) {
      return l10n.validationEmailRequired;
    }
    if (!value.contains('@')) return l10n.validationEmailInvalid;
    return null;
  }

  /// Inline error for a "confirm password" field, or null when it matches.
  static String? confirmPassword(
    AppLocalizations l10n,
    String? value,
    String password,
  ) {
    if (value == null || value.isEmpty) {
      return l10n.validationConfirmPasswordRequired;
    }
    if (value != password) return l10n.validationPasswordsDontMatch;
    return null;
  }
}
