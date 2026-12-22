import 'package:equatable/equatable.dart';

class ContactEntity extends Equatable {
  const ContactEntity({
    required this.id,
    required this.name,
    required this.email,
    this.about = 'Hey there! I am using Namma Chat',
    this.isOnline = false,
  });

  final String id;
  final String name;
  final String email;
  final String about;
  final bool isOnline;

  @override
  List<Object?> get props => [id, name, email, about, isOnline];
}
