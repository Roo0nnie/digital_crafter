import 'package:mobile/core/theme/app_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/services/analytics/feature_flags.dart';
import 'package:mobile/shared/widgets/section_header.dart';
import 'package:mobile/shared/widgets/settings_group.dart';

/// The PostHog flag that switches this section on.
const kPreviewFeaturesFlag = 'mobile-preview';

/// A Settings section that exists only while the `mobile-preview` flag is on.
///
/// It is the template's worked example of a feature flag: flip the flag in
/// PostHog, relaunch, and the section appears or disappears once the fresh
/// flags arrive. While the flag is
/// loading, off, or unreadable, nothing is rendered, so the screen is the one
/// it was before flags existed.
class PreviewFeaturesTile extends ConsumerWidget {
  const PreviewFeaturesTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled =
        ref.watch(featureFlagProvider(kPreviewFeaturesFlag)).value ?? false;
    if (!enabled) return const SizedBox.shrink();

    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.previewSection),
        SettingsGroup(
          children: [
            ListTile(
              leading: const Icon(Icons.science_outlined),
              title: Text(l10n.previewFeaturesTitle),
              subtitle: Text(l10n.previewFeaturesSubtitle),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
      ],
    );
  }
}
