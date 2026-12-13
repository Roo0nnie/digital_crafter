import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/navigation/app_router.dart';
import 'package:mobile/core/theme/app_styles.dart';
import 'package:mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mobile/features/auth/presentation/utils/auth_error_message.dart';
import 'package:mobile/features/auth/presentation/utils/auth_validation.dart';
import 'package:mobile/features/auth/presentation/widgets/auth_form_scaffold.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/shared/widgets/app_button.dart';
import 'package:mobile/shared/widgets/app_text_field.dart';

/// Asks for a password-reset email.
///
/// The confirmation reads the same whether or not the address has an
/// account, so this screen cannot be used to find out who has one.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .requestPasswordReset(email: _email.text.trim());
      if (mounted) setState(() => _sent = true);
    } catch (error) {
      if (mounted) {
        showAuthMessage(context, authErrorMessage(context.l10n, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_sent) {
      return AuthFormScaffold(
        icon: Icons.mark_email_read_outlined,
        title: l10n.checkEmailTitle,
        subtitle: l10n.forgotPasswordSent(_email.text.trim()),
        children: [
          AppButton(
            onPressed: () => context.go(AppRoutes.login),
            child: Text(l10n.backToSignIn),
          ),
        ],
      );
    }

    return AuthFormScaffold(
      icon: Icons.lock_reset_rounded,
      title: l10n.forgotPasswordTitle,
      subtitle: l10n.forgotPasswordSubtitle,
      children: [
        Form(
          key: _formKey,
          child: AppTextField(
            controller: _email,
            labelText: l10n.fieldEmail,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            prefixIcon: const Icon(Icons.email_outlined),
            validator: (value) => AuthValidation.email(l10n, value),
            onFieldSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(height: AppSpacing.s24),
        AppButton(
          onPressed: _busy ? null : _submit,
          isLoading: _busy,
          child: Text(l10n.forgotPasswordSubmit),
        ),
      ],
    );
  }
}
