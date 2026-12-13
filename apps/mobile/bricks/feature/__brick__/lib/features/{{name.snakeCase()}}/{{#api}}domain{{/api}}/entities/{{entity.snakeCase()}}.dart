import 'package:freezed_annotation/freezed_annotation.dart';

part '{{entity.snakeCase()}}.freezed.dart';

/// The {{entity.pascalCase()}} as the app uses it.
///
/// No JSON here: the wire shape lives in `{{entity.pascalCase()}}Dto`, so a
/// backend rename only touches the data layer. Replace the fields with the
/// real ones; keep them in step with the DTO.
@freezed
abstract class {{entity.pascalCase()}} with _${{entity.pascalCase()}} {
  const factory {{entity.pascalCase()}}({
    required String id,
    required String name,
    DateTime? createdAt,
  }) = _{{entity.pascalCase()}};
}
