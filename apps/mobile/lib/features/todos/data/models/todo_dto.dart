import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mobile/features/todos/domain/entities/todo.dart';

part 'todo_dto.freezed.dart';
part 'todo_dto.g.dart';

/// The todo as the backend sends it: `TodoSchema` in
/// `packages/contracts/src/modules/v1/examples/todos/todos.schema.ts`.
@freezed
abstract class TodoDto with _$TodoDto {
  const TodoDto._();

  const factory TodoDto({
    required int id,
    required String title,
    @Default(false) bool completed,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _TodoDto;

  factory TodoDto.fromJson(Map<String, dynamic> json) =>
      _$TodoDtoFromJson(json);

  Todo toEntity() => Todo(
    id: id,
    title: title,
    completed: completed,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}
