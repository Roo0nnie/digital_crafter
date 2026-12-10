import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';

part 'user_dto.freezed.dart';
part 'user_dto.g.dart';

/// The user object in Better Auth responses.
@freezed
abstract class UserDto with _$UserDto {
  const UserDto._();

  const factory UserDto({
    required String id,
    required String name,
    required String email,
    String? image,
    @Default(false) bool emailVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _UserDto;

  factory UserDto.fromJson(Map<String, dynamic> json) =>
      _$UserDtoFromJson(json);

  User toEntity() => User(
    id: id,
    name: name,
    email: email,
    image: image,
    emailVerified: emailVerified,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}
