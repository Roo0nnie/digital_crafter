import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/core/error/failure_message.dart';
import 'package:mobile/core/theme/app_styles.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/shared/widgets/offline_banner.dart';

/// Renders an [AsyncValue] with the app's standard loading, error and empty
/// states, so every screen shows them the same way.
///
/// ```dart
/// AsyncValueView(
///   value: ref.watch(todosListProvider),
///   onRetry: () => ref.invalidate(todosListProvider),
///   isEmpty: (todos) => todos.isEmpty,
///   empty: EmptyView(icon: Icons.checklist_rounded, title: context.l10n.todosEmpty),
///   data: (todos) => TodoList(todos: todos),
/// )
/// ```
///
/// While a refresh is in flight the previous data stays on screen (Riverpod
/// keeps it in [AsyncValue.value]); the loading view shows only when there is
/// nothing yet to show.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.isEmpty,
    this.empty,
    this.errorTitle,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;

  /// Shown as a Retry button on the error view. Omit to hide the button.
  final VoidCallback? onRetry;

  /// When it returns true for the loaded data, [empty] is shown instead.
  final bool Function(T data)? isEmpty;
  final Widget? empty;

  /// Defaults to the generic error heading.
  final String? errorTitle;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: true,
      data: (loaded) {
        final emptyView = empty;
        if (emptyView != null && (isEmpty?.call(loaded) ?? false)) {
          return emptyView;
        }
        return data(loaded);
      },
      loading: () => const LoadingView(),
      error: (error, _) =>
          ErrorView(title: errorTitle, error: error, onRetry: onRetry),
    );
  }
}

/// Centered progress indicator.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

/// Full-area error state.
///
/// Shows [error] through [FailureMessage.failureMessage]: a fixed, translated
/// sentence per failure type. Never pass a server message or `error.toString()` here.
///
/// A connection failure with [onRetry] also retries by itself when the device
/// comes back online.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.title, this.onRetry});

  final Object error;

  /// Defaults to the generic error heading.
  final String? title;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final view = Center(
      child: Padding(
        padding: AppInsets.screenH,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: AppSpacing.group),
            Text(
              title ?? l10n.commonErrorTitle,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.label),
            Text(
              l10n.failureMessage(error),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.group),
              FilledButton.tonal(
                onPressed: onRetry,
                child: Text(l10n.commonRetry),
              ),
            ],
          ],
        ),
      ),
    );

    final retry = onRetry;
    final offlineFailure = error is NetworkFailure || error is TimeoutFailure;
    if (retry == null || !offlineFailure) return view;
    return RetryOnReconnect(onReconnect: retry, child: view);
  }
}

/// Full-area empty state: an icon, a title and an optional hint.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
  });

  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    return Center(
      child: Padding(
        padding: AppInsets.screenH,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: onSurface.withValues(alpha: 0.15)),
            const SizedBox(height: AppSpacing.section),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: onSurface.withValues(alpha: 0.6),
                letterSpacing: -0.5,
                height: 1.1,
              ),
            ),
            if (message case final message?) ...[
              const SizedBox(height: AppSpacing.label),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: onSurface.withValues(alpha: 0.38),
                  height: 1.47,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
