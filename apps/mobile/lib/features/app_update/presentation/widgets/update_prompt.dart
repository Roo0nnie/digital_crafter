import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/features/app_update/domain/entities/update_status.dart';
import 'package:mobile/features/app_update/presentation/providers/update_status_provider.dart';
import 'package:mobile/features/app_update/presentation/widgets/open_store.dart';
import 'package:mobile/l10n/l10n.dart';

/// Offers an optional update once a newer version is published.
///
/// Wraps the signed-in shell, so the offer never interrupts sign-in or an
/// emailed link. "Later" is remembered per version: the offer returns only
/// for a newer one. Choosing "Update" is not remembered, so a user who comes
/// back without updating is asked again on the next launch.
class UpdatePrompt extends ConsumerStatefulWidget {
  const UpdatePrompt({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UpdatePrompt> createState() => _UpdatePromptState();
}

class _UpdatePromptState extends ConsumerState<UpdatePrompt> {
  /// Offered once per version per launch, whatever the answer.
  final _offered = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeOffer(ref.read(updateStatusControllerProvider));
    });
  }

  Future<void> _maybeOffer(UpdateStatus status) async {
    if (status is! UpdateAvailable) return;
    final controller = ref.read(updateStatusControllerProvider.notifier);
    final version = status.latestVersion.toString();
    if (_offered.contains(version) || !controller.shouldPrompt(status)) return;
    _offered.add(version);

    final l10n = context.l10n;
    final storeUrl = status.storeUrl;
    final update = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.updateAvailableTitle),
        content: Text(l10n.updateAvailableBody(version)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.updateLater),
          ),
          if (storeUrl != null)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.updateAction),
            ),
        ],
      ),
    );

    if (!mounted) return;
    if (update == true && storeUrl != null) {
      await openStore(context, ref, storeUrl);
    } else {
      await controller.dismiss(status);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(updateStatusControllerProvider, (_, next) => _maybeOffer(next));
    return widget.child;
  }
}
