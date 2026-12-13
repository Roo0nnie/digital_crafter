import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/theme/app_styles.dart';
import 'package:mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mobile/features/auth/presentation/utils/auth_error_message.dart';
import 'package:mobile/features/auth/presentation/utils/auth_validation.dart';
import 'package:mobile/features/auth/presentation/widgets/auth_form_scaffold.dart';
import 'package:mobile/features/auth/presentation/widgets/password_field.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/shared/widgets/app_button.dart';

/// Changes the signed-in user's password. Opens inside the Profile tab
/// (`/profile/change-password`).
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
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
          .changePassword(
            currentPassword: _current.text,
            newPassword: _password.text,
          );
      if (!mounted) return;
      showAuthMessage(context, context.l10n.changePasswordDone);
      context.pop();
    } catch (error) {
      if (mounted) {
        showAuthMessage(
          context,
          changePasswordErrorMessage(context.l10n, error),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.changePasswordTitle)),
      body: SingleChildScrollView(
        padding: AppInsets.screen,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PasswordField(
                controller: _current,
                labelText: l10n.fieldCurrentPassword,
                autofocus: true,
                validator: (value) => (value == null || value.isEmpty)
                    ? l10n.validationCurrentPasswordRequired
                    : null,
              ),
              const SizedBox(height: AppSpacing.s12),
              PasswordField(
                controller: _password,
                labelText: l10n.fieldNewPassword,
                isNewPassword: true,
                validator: (value) => AuthValidation.password(l10n, value),
              ),
              const SizedBox(height: AppSpacing.s12),
              PasswordField(
                controller: _confirm,
                labelText: l10n.fieldConfirmNewPassword,
                isNewPassword: true,
                textInputAction: TextInputAction.done,
                validator: (value) =>
                    AuthValidation.confirmPassword(l10n, value, _password.text),
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.label),
              Text(
                l10n.changePasswordHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.s24),
              AppButton(
                onPressed: _busy ? null : _submit,
                isLoading: _busy,
                child: Text(l10n.changePasswordTitle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
