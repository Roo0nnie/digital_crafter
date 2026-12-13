import 'package:freezed_annotation/freezed_annotation.dart';

part 'todo.freezed.dart';

/// A todo as the app uses it.
///
/// No JSON here: the wire shape lives in `TodoDto`, so a backend rename only
/// touches the data layer.
@freezed
abstract class Todo with _$Todo {
  const factory Todo({
    required int id,
    required String title,
    @Default(false) bool completed,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _Todo;
}
