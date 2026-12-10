import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/navigation/app_router.dart';
import 'package:mobile/core/theme/app_styles.dart';
import 'package:mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mobile/features/auth/presentation/utils/auth_error_message.dart';
import 'package:mobile/features/auth/presentation/utils/auth_validation.dart';
import 'package:mobile/features/auth/presentation/widgets/auth_form_scaffold.dart';
import 'package:mobile/features/auth/presentation/widgets/password_field.dart';
import 'package:mobile/shared/widgets/app_button.dart';

/// Sets a new password from the emailed link (`/reset-password?token=`).
///
/// Opened by an app link, so it works signed in or out and before
/// onboarding; see `appRedirect`.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, required this.token});

  /// From the link's query string. Never logged or shown.
  final String? token;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

enum _Outcome { form, done, invalidLink }

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  late _Outcome _outcome = (widget.token?.isNotEmpty ?? false)
      ? _Outcome.form
      : _Outcome.invalidLink;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(token: widget.token!, newPassword: _password.text);
      if (mounted) setState(() => _outcome = _Outcome.done);
    } catch (error) {
      if (!mounted) return;
      if (isInvalidLinkFailure(error)) {
        setState(() => _outcome = _Outcome.invalidLink);
      } else {
        showAuthMessage(context, authErrorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (_outcome) {
      _Outcome.done => AuthFormScaffold(
        icon: Icons.check_circle_outline,
        title: 'Password updated',
        subtitle: 'Sign in with your new password.',
        children: [
          // /login sends a signed-in user on to Home.
          AppButton(
            onPressed: () => context.go(AppRoutes.login),
            child: const Text('Continue'),
          ),
        ],
      ),
      _Outcome.invalidLink => AuthFormScaffold(
        icon: Icons.link_off_rounded,
        title: 'Link expired',
        subtitle: invalidLinkMessage,
        children: [
          AppButton(
            onPressed: () => context.go(AppRoutes.forgotPassword),
            child: const Text('Request a new link'),
          ),
        ],
      ),
      _Outcome.form => AuthFormScaffold(
        icon: Icons.lock_reset_rounded,
        title: 'Set a new password',
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PasswordField(
                  controller: _password,
                  labelText: 'New password',
                  autofocus: true,
                  isNewPassword: true,
                  validator: AuthValidation.password,
                ),
                const SizedBox(height: AppSpacing.s12),
                PasswordField(
                  controller: _confirm,
                  labelText: 'Confirm new password',
                  isNewPassword: true,
                  textInputAction: TextInputAction.done,
                  validator: (value) =>
                      AuthValidation.confirmPassword(value, _password.text),
                  onFieldSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          AppButton(
            onPressed: _busy ? null : _submit,
            isLoading: _busy,
            child: const Text('Update password'),
          ),
        ],
      ),
    };
  }
}
