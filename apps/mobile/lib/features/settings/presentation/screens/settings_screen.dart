import 'package:mobile/core/theme/app_styles.dart';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toastification/toastification.dart';
import 'package:mobile/core/tour/tour_item.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/core/tour/tour_provider.dart';
import 'package:mobile/features/settings/presentation/widgets/notification_settings_tile.dart';
import 'package:mobile/features/settings/presentation/widgets/preview_features_tile.dart';
import 'package:mobile/features/onboarding/presentation/providers/onboarding_provider.dart';
import 'package:mobile/core/theme/theme_provider.dart';
import 'package:mobile/core/tour/tour_storage_service.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/shared/widgets/app_card.dart';
import 'package:mobile/shared/widgets/section_header.dart';
import 'package:mobile/shared/widgets/settings_group.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final themeMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabSettings)),
      body: ListView(
        children: [
          // User info section
          TourItem(
            tabIndex: 3,
            order: 0,
            title: l10n.tourProfileTitle,
            description: l10n.tourProfileBody,
            child: AppCard(
              margin: const EdgeInsets.all(AppSpacing.s16),
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(
                      (user?.name.isNotEmpty == true)
                          ? user!.name[0].toUpperCase()
                          : '?',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? l10n.userUnknown,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s4),
                        Text(
                          user?.email ?? '',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Theme section
          TourItem(
            tabIndex: 3,
            order: 1,
            title: l10n.tourThemeTitle,
            description: l10n.tourThemeBody,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(title: l10n.settingsAppearance),
                SettingsGroup(
                  children: [
                    RadioGroup<ThemeMode>(
                      groupValue: themeMode,
                      onChanged: (mode) {
                        if (mode != null) {
                          ref
                              .read(themeControllerProvider.notifier)
                              .setThemeMode(mode);
                        }
                      },
                      child: Column(
                        children: [
                          RadioListTile<ThemeMode>(
                            title: Text(l10n.themeSystem),
                            subtitle: Text(l10n.themeSystemHint),
                            value: ThemeMode.system,
                          ),
                          RadioListTile<ThemeMode>(
                            title: Text(l10n.themeLight),
                            value: ThemeMode.light,
                          ),
                          RadioListTile<ThemeMode>(
                            title: Text(l10n.themeDark),
                            value: ThemeMode.dark,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s16),

          // Shown only while notifications are off.
          const NotificationSettingsTile(),

          // Shown only while the `mobile-preview` PostHog flag is on.
          const PreviewFeaturesTile(),

          // Actions section
          SectionHeader(title: l10n.settingsAccount),
          SettingsGroup(
            children: [
              TourItem(
                tabIndex: 3,
                order: 2,
                title: l10n.tourReplayTitle,
                description: l10n.tourReplayBody,
                child: ListTile(
                  leading: const Icon(Icons.tour_outlined),
                  title: Text(l10n.settingsTakeTour),
                  subtitle: Text(l10n.settingsTakeTourHint),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                  ),
                  onTap: () {
                    final userId = ref.read(currentUserProvider)?.id;
                    if (userId != null) {
                      ref.read(tourStorageServiceProvider).resetTour(userId);
                    }
                    ref.read(tourTriggerProvider.notifier).trigger();
                  },
                ),
              ),
              ListTile(
                leading: const Icon(Icons.replay_outlined),
                title: Text(l10n.settingsResetOnboarding),
                subtitle: Text(l10n.settingsResetOnboardingHint),
                trailing: Icon(
                  Icons.chevron_right,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                onTap: () async {
                  await ref
                      .read(onboardingStateProvider.notifier)
                      .resetOnboarding();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          elevation: 0,
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: Colors.transparent,
                          content: AwesomeSnackbarContent(
                            title: l10n.settingsOnboardingResetTitle,
                            message: l10n.settingsOnboardingResetMessage,
                            contentType: ContentType.success,
                          ),
                        ),
                      );
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.logout, color: theme.colorScheme.error),
                title: Text(
                  l10n.signOut,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(l10n.signOut),
                      content: Text(l10n.signOutConfirm),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: Text(l10n.commonCancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: Text(l10n.signOut),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await ref.read(authStateProvider.notifier).signOut();
                    toastification.show(
                      title: Text(l10n.signOutDone),
                      type: ToastificationType.success,
                      autoCloseDuration: const Duration(seconds: 2),
                      style: ToastificationStyle.flat,
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
        ],
      ),
    );
  }
}
