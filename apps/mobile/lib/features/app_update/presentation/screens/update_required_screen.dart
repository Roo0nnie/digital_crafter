import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/core/theme/app_styles.dart';
import 'package:mobile/features/app_update/domain/entities/update_status.dart';
import 'package:mobile/features/app_update/presentation/providers/update_status_provider.dart';
import 'package:mobile/features/app_update/presentation/widgets/open_store.dart';
import 'package:mobile/l10n/l10n.dart';

/// Shown instead of the whole app while this build is below the minimum
/// version. The router sends every location here; back does nothing.
class UpdateRequiredScreen extends ConsumerWidget {
  const UpdateRequiredScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = ref.watch(updateStatusControllerProvider);
    final storeUrl = status is UpdateRequired ? status.storeUrl : null;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.system_update_rounded,
                    size: 64,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  Text(
                    l10n.updateRequiredTitle,
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Text(
                    storeUrl == null
                        ? l10n.updateRequiredBodyNoStore
                        : l10n.updateRequiredBody,
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  if (storeUrl != null) ...[
                    const SizedBox(height: AppSpacing.s32),
                    FilledButton(
                      onPressed: () => openStore(context, ref, storeUrl),
                      child: Text(l10n.updateAction),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
