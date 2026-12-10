import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/theme/app_styles.dart';
import 'package:mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mobile/features/auth/presentation/utils/auth_error_message.dart';
import 'package:mobile/features/auth/presentation/utils/auth_validation.dart';
import 'package:mobile/features/auth/presentation/widgets/auth_form_scaffold.dart';
import 'package:mobile/features/auth/presentation/widgets/password_field.dart';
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
      showAuthMessage(
        context,
        'Password changed. Your other devices were signed out.',
      );
      context.pop();
    } catch (error) {
      if (mounted) showAuthMessage(context, changePasswordErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change password')),
      body: SingleChildScrollView(
        padding: AppInsets.screen,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PasswordField(
                controller: _current,
                labelText: 'Current password',
                autofocus: true,
                validator: (value) => (value == null || value.isEmpty)
                    ? 'Please enter your current password'
                    : null,
              ),
              const SizedBox(height: AppSpacing.s12),
              PasswordField(
                controller: _password,
                labelText: 'New password',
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
              const SizedBox(height: AppSpacing.label),
              Text(
                'Changing your password signs you out on every other device.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.s24),
              AppButton(
                onPressed: _busy ? null : _submit,
                isLoading: _busy,
                child: const Text('Change password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
