import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  const UserEntity({
    required this.id,
    required this.name,
    required this.email,
    this.username,
    this.bio = '',
    this.phone = '',
    this.photoPath,
  });

  final String id;
  final String name;
  final String email;
  final String? username;
  final String bio;
  final String phone;
  final String? photoPath;

  @override
  List<Object?> get props => [id, name, email, username, bio, phone, photoPath];
}
