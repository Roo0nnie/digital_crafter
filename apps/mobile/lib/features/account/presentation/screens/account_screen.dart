import 'package:mobile/core/theme/app_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/navigation/app_router.dart';
import 'package:mobile/core/tour/tour_item.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/account/presentation/widgets/delete_account_tile.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/shared/widgets/app_card.dart';
import 'package:mobile/shared/widgets/section_header.dart';
import 'package:mobile/shared/widgets/settings_group.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final theme = Theme.of(context);
    final l10n = context.l10n;
    // Dates in the user's locale: 12 Mar 2026, Mar 12, 2026, 2026年3月12日.
    final dates = MaterialLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: TourItem(
          tabIndex: 2,
          order: 0,
          title: l10n.tourProfileTitle,
          description: l10n.tourAccountBody,
          child: Text(l10n.tabProfile),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
        children: [
          // Avatar + name header
          TourItem(
            tabIndex: 2,
            order: 1,
            title: l10n.tourAvatarTitle,
            description: l10n.tourAvatarBody,
            child: AppCard(
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    backgroundImage: user?.image != null
                        ? NetworkImage(user!.image!)
                        : null,
                    child: user?.image == null
                        ? Text(
                            (user?.name.isNotEmpty == true)
                                ? user!.name[0].toUpperCase()
                                : '?',
                            style: theme.textTheme.headlineLarge?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  Text(
                    user?.name ?? l10n.userUnknown,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                      letterSpacing: -0.5,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    user?.email ?? '',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      height: 1.47,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),

          // Account details section
          TourItem(
            tabIndex: 2,
            order: 2,
            title: l10n.tourAccountDetailsTitle,
            description: l10n.tourAccountDetailsBody,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(title: l10n.accountInformation),
                SettingsGroup(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.badge_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(l10n.accountUserId),
                      subtitle: Text(
                        user?.id ?? '—',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    ListTile(
                      leading: Icon(
                        Icons.email_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(l10n.fieldEmail),
                      subtitle: Text(user?.email ?? '—'),
                      trailing: user?.emailVerified == true
                          ? Chip(
                              label: Text(l10n.accountEmailVerified),
                              avatar: Icon(
                                Icons.check_circle,
                                size: 16,
                                color: theme.colorScheme.primary,
                              ),
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
                              side: BorderSide.none,
                              labelStyle: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            )
                          : Chip(
                              label: Text(l10n.accountEmailUnverified),
                              backgroundColor: theme.colorScheme.errorContainer,
                              side: BorderSide.none,
                              labelStyle: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onErrorContainer,
                              ),
                            ),
                    ),
                    ListTile(
                      leading: Icon(
                        Icons.calendar_today_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(l10n.accountMemberSince),
                      subtitle: Text(
                        user?.createdAt != null
                            ? dates.formatMediumDate(user!.createdAt!)
                            : '—',
                      ),
                    ),
                    if (user?.updatedAt != null)
                      ListTile(
                        leading: Icon(
                          Icons.update_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(l10n.accountLastUpdated),
                        subtitle: Text(
                          dates.formatMediumDate(user!.updatedAt!),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s16),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(title: l10n.accountSecurity),
              SettingsGroup(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.password_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(l10n.changePasswordTitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go(AppRoutes.changePassword),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),

          // Account deletion. Deliberately not wrapped in a TourItem: the
          // feature tour walks a new user through the screen, and the one
          // irreversible action on it is not something to highlight.
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(title: l10n.accountDangerZone),
              const SettingsGroup(children: [DeleteAccountTile()]),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
        ],
      ),
    );
  }
}
