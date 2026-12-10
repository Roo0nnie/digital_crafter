import 'package:flutter/material.dart';
import 'package:mobile/core/error/failure_message.dart';
import 'package:mobile/core/theme/app_styles.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toastification/toastification.dart';
import 'package:mobile/core/tour/tour_item.dart';
import 'package:mobile/features/todos/domain/entities/todo.dart';
import 'package:mobile/features/todos/presentation/providers/todos_provider.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: TourItem(
          tabIndex: 1,
          order: 0,
          title: 'Your Todo List',
          description:
              'View, complete, and swipe to delete your tasks here. '
              'Pull down to refresh.',
          child: const Text('Todos'),
        ),
      ),
      body: AsyncValueView(
        value: todosAsync,
        errorTitle: 'Failed to load todos',
        onRetry: () => ref.invalidate(todosListProvider),
        isEmpty: (todos) => todos.isEmpty,
        empty: const EmptyView(
          icon: Icons.checklist_rounded,
          title: 'No tasks yet',
          message: 'Tap + to create one',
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
        title: 'Add Todo',
        description: 'Tap here to create a new task.',
        child: FloatingActionButton(
          onPressed: () => _showCreateDialog(context, ref),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final controller = TextEditingController();

    showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'New Todo',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        content: AppTextField(
          controller: controller,
          autofocus: true,
          labelText: 'What needs to be done?',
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
              'Cancel',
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
            child: const Text('Add'),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: AppRadii.mediumRadius),
      ),
    ).then((title) {
      if (title != null && title.isNotEmpty) {
        _runMutation(
          () => ref.read(todosListProvider.notifier).createTodo(title: title),
          success: 'Todo created',
        );
      }
    });
  }
}

/// Runs a todo mutation and reports the outcome.
///
/// The success toast waits for the server, and a failure shows its fixed
/// [FailureMessage.userMessage] instead of escaping as an unhandled error.
/// The provider has already rolled back any optimistic change by then.
Future<void> _runMutation(
  Future<void> Function() mutation, {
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
      title: Text(error.userMessage),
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
    return TaskTile(
      tileKey: ValueKey(todo.id),
      title: todo.title,
      isCompleted: todo.completed,
      onToggle: (_) => _runMutation(
        () => ref.read(todosListProvider.notifier).toggleTodo(todo),
        success: todo.completed ? 'Todo uncompleted' : 'Todo completed',
        successType: todo.completed
            ? ToastificationType.info
            : ToastificationType.success,
      ),
      confirmDismiss: () async {
        return showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete Todo'),
            content: Text('Delete "${todo.title}"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              AppButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Delete'),
              ),
            ],
            shape: RoundedRectangleBorder(borderRadius: AppRadii.mediumRadius),
          ),
        );
      },
      onDismissed: () => _runMutation(
        () => ref.read(todosListProvider.notifier).deleteTodo(todo.id),
        success: 'Todo deleted',
        successType: ToastificationType.info,
      ),
    );
  }
}
