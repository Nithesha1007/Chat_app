import 'package:namma_chat/features/auth/domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.name,
    required super.email,
    super.username,
    super.bio,
    super.phone,
    super.photoPath,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        username: json['username'] as String?,
        bio: (json['bio'] as String?) ?? '',
        phone: (json['phone'] as String?) ?? '',
        photoPath: json['photoPath'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'username': username,
        'bio': bio,
        'phone': phone,
        'photoPath': photoPath,
      };
}
