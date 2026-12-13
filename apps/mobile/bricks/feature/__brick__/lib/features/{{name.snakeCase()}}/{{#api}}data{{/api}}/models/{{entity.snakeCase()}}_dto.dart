import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mobile/features/{{name.snakeCase()}}/domain/entities/{{entity.snakeCase()}}.dart';

part '{{entity.snakeCase()}}_dto.freezed.dart';
part '{{entity.snakeCase()}}_dto.g.dart';

/// The {{entity.pascalCase()}} as the backend sends it. Mirror the Zod schema
/// in `packages/contracts`, field for field.
@freezed
abstract class {{entity.pascalCase()}}Dto with _${{entity.pascalCase()}}Dto {
  const {{entity.pascalCase()}}Dto._();

  const factory {{entity.pascalCase()}}Dto({
    required String id,
    required String name,
    DateTime? createdAt,
  }) = _{{entity.pascalCase()}}Dto;

  factory {{entity.pascalCase()}}Dto.fromJson(Map<String, dynamic> json) =>
      _${{entity.pascalCase()}}DtoFromJson(json);

  {{entity.pascalCase()}} toEntity() =>
      {{entity.pascalCase()}}(id: id, name: name, createdAt: createdAt);
}
