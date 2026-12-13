import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/core/theme/app_styles.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/services/connectivity/connectivity_provider.dart';

/// A strip across the top of every screen while the device has no network.
///
/// Installed once, in `MaterialApp.builder` (`app.dart`), so no screen has to
/// know about it. It pushes the app down rather than covering it, and takes
/// over the status-bar inset while shown so nothing sits under it twice.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(isOnlineProvider).value ?? true;
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: online
              ? const SizedBox(width: double.infinity)
              : Semantics(
                  // Announced when it appears, without moving focus.
                  liveRegion: true,
                  child: Material(
                    color: colors.inverseSurface,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s16,
                          vertical: AppSpacing.s8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.cloud_off_rounded,
                              size: 18,
                              color: colors.onInverseSurface,
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            Expanded(
                              child: Text(
                                context.l10n.offlineBanner,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: colors.onInverseSurface),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        ),
        Expanded(
          child: online
              ? child
              : MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: child,
                ),
        ),
      ],
    );
  }
}

/// Calls [onReconnect] when the device comes back online.
///
/// [ErrorView] wraps itself in this for connection failures, so a screen
/// that failed offline loads by itself once the network returns, without the
/// user finding the Retry button.
class RetryOnReconnect extends ConsumerWidget {
  const RetryOnReconnect({
    super.key,
    required this.onReconnect,
    required this.child,
  });

  final VoidCallback onReconnect;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(isOnlineProvider, (previous, next) {
      if (previous?.value == false && next.value == true) onReconnect();
    });
    return child;
  }
}
