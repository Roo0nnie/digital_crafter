import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/navigation/app_router.dart';
import 'package:mobile/core/theme/app_styles.dart';
import 'package:mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/auth/presentation/utils/auth_error_message.dart';
import 'package:mobile/features/auth/presentation/utils/auth_validation.dart';
import 'package:mobile/features/auth/presentation/widgets/auth_form_scaffold.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/shared/widgets/app_button.dart';
import 'package:mobile/shared/widgets/app_text_field.dart';
import 'package:mobile/shared/widgets/state_views.dart';

/// Email verification, in two modes:
///
/// - With a [token] (opened from the emailed link, `/verify-email?token=`):
///   verifies on open and shows the result.
/// - Without one (after sign-up, or a sign-in refused as unverified): says to
///   check the inbox and offers to resend the link.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key, this.token, this.email});

  /// From the link's query string. Never logged or shown.
  final String? token;

  /// The address to resend to, when the app already knows it. Passed as
  /// route `extra`, never in the URL, so it stays out of logs and analytics.
  final String? email;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

enum _Outcome { checkInbox, verifying, verified, invalidLink, failed }

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  late _Outcome _outcome;
  Object? _error;

  @override
  void initState() {
    super.initState();
    final hasToken = widget.token?.isNotEmpty ?? false;
    _outcome = hasToken ? _Outcome.verifying : _Outcome.checkInbox;
    if (hasToken) _verify();
  }

  Future<void> _verify() async {
    setState(() => _outcome = _Outcome.verifying);
    try {
      await ref.read(authRepositoryProvider).verifyEmail(token: widget.token!);
      // A signed-in user's session now says verified; pick that up.
      await ref.read(authStateProvider.notifier).refreshSession();
      if (mounted) setState(() => _outcome = _Outcome.verified);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _outcome = isInvalidLinkFailure(error)
            ? _Outcome.invalidLink
            : _Outcome.failed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return switch (_outcome) {
      _Outcome.verifying => const Scaffold(body: LoadingView()),
      _Outcome.verified => AuthFormScaffold(
        icon: Icons.verified_outlined,
        title: l10n.verifyEmailDoneTitle,
        subtitle: l10n.verifyEmailDoneSubtitle,
        children: [
          // /login sends a signed-in user on to Home.
          AppButton(
            onPressed: () => context.go(AppRoutes.login),
            child: Text(l10n.commonContinue),
          ),
        ],
      ),
      _Outcome.failed => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          title: l10n.verifyEmailFailedTitle,
          error: _error!,
          onRetry: _verify,
        ),
      ),
      _Outcome.invalidLink => AuthFormScaffold(
        icon: Icons.link_off_rounded,
        title: l10n.linkExpiredTitle,
        subtitle: l10n.authInvalidLink,
        children: [_ResendForm(email: widget.email)],
      ),
      _Outcome.checkInbox => AuthFormScaffold(
        icon: Icons.mark_email_unread_outlined,
        title: l10n.verifyEmailCheckInboxTitle,
        subtitle: switch (widget.email) {
          null => l10n.verifyEmailCheckInbox,
          final email => l10n.verifyEmailSentTo(email),
        },
        children: [_ResendForm(email: widget.email)],
      ),
    };
  }
}

/// Resends the verification email, asking for the address when the screen
/// was opened without one.
class _ResendForm extends ConsumerStatefulWidget {
  const _ResendForm({this.email});

  final String? email;

  @override
  ConsumerState<_ResendForm> createState() => _ResendFormState();
}

class _ResendFormState extends ConsumerState<_ResendForm> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    // The form exists only when the address has to be typed in.
    final form = _formKey.currentState;
    if (form != null && !form.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .resendVerificationEmail(email: _email.text.trim());
      if (mounted) {
        // Same wording whatever the address's state: it must not reveal
        // whether an account exists or is already verified.
        showAuthMessage(context, context.l10n.verifyEmailResent);
      }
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.email == null) ...[
          Form(
            key: _formKey,
            child: AppTextField(
              controller: _email,
              labelText: l10n.fieldEmail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              prefixIcon: const Icon(Icons.email_outlined),
              validator: (value) => AuthValidation.email(l10n, value),
              onFieldSubmitted: (_) => _resend(),
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
        ],
        AppButton(
          onPressed: _busy ? null : _resend,
          isLoading: _busy,
          child: Text(l10n.verifyEmailResendSubmit),
        ),
        const SizedBox(height: AppSpacing.s12),
        AppTextButton(
          onPressed: () => context.go(AppRoutes.login),
          child: Text(l10n.backToSignIn),
        ),
      ],
    );
  }
}
