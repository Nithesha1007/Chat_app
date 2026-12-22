part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password});
  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

class AuthSignUpRequested extends AuthEvent {
  const AuthSignUpRequested({
    required this.name,
    required this.email,
    required this.password,
  });
  final String name;
  final String email;
  final String password;

  @override
  List<Object?> get props => [name, email, password];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthProfileUpdated extends AuthEvent {
  const AuthProfileUpdated({
    required this.name,
    this.username,
    required this.bio,
    required this.phone,
    this.photoPath,
  });
  final String name;
  final String? username;
  final String bio;
  final String phone;
  final String? photoPath;

  @override
  List<Object?> get props => [name, username, bio, phone, photoPath];
}

class AuthDeleteRequested extends AuthEvent {
  const AuthDeleteRequested(this.password);
  final String password;

  @override
  List<Object?> get props => [password];
}
