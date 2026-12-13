import 'package:freezed_annotation/freezed_annotation.dart';

part 'user.freezed.dart';

/// The signed-in user, as the app uses it.
@freezed
abstract class User with _$User {
  const factory User({
    required String id,
    required String name,
    required String email,
    String? image,
    @Default(false) bool emailVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _User;
}
