import 'package:flutter/material.dart';
import 'package:mobile/core/error/failure_message.dart';
import 'package:mobile/core/theme/app_styles.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toastification/toastification.dart';
import 'package:mobile/core/tour/tour_item.dart';
import 'package:mobile/features/todos/domain/entities/todo.dart';
import 'package:mobile/features/todos/presentation/providers/todos_provider.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/shared/widgets/task_tile.dart';
import 'package:mobile/shared/widgets/app_text_field.dart';
import 'package:mobile/shared/widgets/app_button.dart';
import 'package:mobile/shared/widgets/state_views.dart';

class TodosScreen extends ConsumerWidget {
  const TodosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todosAsync = ref.watch(todosListProvider);
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: TourItem(
          tabIndex: 1,
          order: 0,
          title: l10n.tourTodosTitle,
          description: l10n.tourTodosBody,
          child: Text(l10n.tabTodos),
        ),
      ),
      body: AsyncValueView(
        value: todosAsync,
        errorTitle: l10n.todosLoadFailed,
        onRetry: () => ref.invalidate(todosListProvider),
        isEmpty: (todos) => todos.isEmpty,
        empty: EmptyView(
          icon: Icons.checklist_rounded,
          title: l10n.todosEmpty,
          message: l10n.todosEmptyHint,
        ),
        data: (todos) => RefreshIndicator(
          onRefresh: () => ref.read(todosListProvider.notifier).refresh(),
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
            itemCount: todos.length,
            separatorBuilder: (context, index) => Divider(
              height: 0.5,
              thickness: 0.5,
              color: theme.colorScheme.outlineVariant,
            ),
            itemBuilder: (context, index) => _TodoItem(todo: todos[index]),
          ),
        ),
      ),
      floatingActionButton: TourItem(
        tabIndex: 1,
        order: 1,
        title: l10n.tourAddTodoTitle,
        description: l10n.tourAddTodoBody,
        child: FloatingActionButton(
          onPressed: () => _showCreateDialog(context, ref),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final controller = TextEditingController();

    showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          l10n.todoNewTitle,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        content: AppTextField(
          controller: controller,
          autofocus: true,
          labelText: l10n.todoNewLabel,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              Navigator.of(ctx).pop(value.trim());
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              l10n.commonCancel,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          AppButton(
            onPressed: () {
              final title = controller.text.trim();
              if (title.isNotEmpty) {
                Navigator.of(ctx).pop(title);
              }
            },
            child: Text(l10n.todoAdd),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: AppRadii.mediumRadius),
      ),
    ).then((title) {
      if (title != null && title.isNotEmpty) {
        _runMutation(
          () => ref.read(todosListProvider.notifier).createTodo(title: title),
          l10n: l10n,
          success: l10n.todoCreated,
        );
      }
    });
  }
}

/// Runs a todo mutation and reports the outcome.
///
/// The success toast waits for the server, and a failure shows its fixed
/// [FailureMessage.failureMessage] instead of escaping as an unhandled error.
/// [l10n] is read before the call: the toast shows after the widget that
/// started it may be gone.
/// The provider has already rolled back any optimistic change by then.
Future<void> _runMutation(
  Future<void> Function() mutation, {
  required AppLocalizations l10n,
  required String success,
  ToastificationType successType = ToastificationType.success,
}) async {
  try {
    await mutation();
    toastification.show(
      title: Text(success),
      type: successType,
      autoCloseDuration: const Duration(seconds: 2),
      style: ToastificationStyle.flat,
    );
  } catch (error) {
    toastification.show(
      title: Text(l10n.failureMessage(error)),
      type: ToastificationType.error,
      autoCloseDuration: const Duration(seconds: 4),
      style: ToastificationStyle.flat,
    );
  }
}

class _TodoItem extends ConsumerWidget {
  const _TodoItem({required this.todo});

  final Todo todo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return TaskTile(
      tileKey: ValueKey(todo.id),
      title: todo.title,
      isCompleted: todo.completed,
      onToggle: (_) => _runMutation(
        () => ref.read(todosListProvider.notifier).toggleTodo(todo),
        l10n: l10n,
        success: todo.completed ? l10n.todoReopened : l10n.todoCompleted,
        successType: todo.completed
            ? ToastificationType.info
            : ToastificationType.success,
      ),
      confirmDismiss: () async {
        return showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.todoDeleteTitle),
            content: Text(l10n.todoDeleteConfirm(todo.title)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l10n.commonCancel),
              ),
              AppButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(l10n.commonDelete),
              ),
            ],
            shape: RoundedRectangleBorder(borderRadius: AppRadii.mediumRadius),
          ),
        );
      },
      onDismissed: () => _runMutation(
        () => ref.read(todosListProvider.notifier).deleteTodo(todo.id),
        l10n: l10n,
        success: l10n.todoDeleted,
        successType: ToastificationType.info,
      ),
    );
  }
}
