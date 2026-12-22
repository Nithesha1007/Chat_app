import 'package:namma_chat/features/contacts/domain/entities/contact_entity.dart';

class ContactModel extends ContactEntity {
  const ContactModel({
    required super.id,
    required super.name,
    required super.email,
    super.about,
    super.isOnline,
  });

  factory ContactModel.fromJson(Map<String, dynamic> json) => ContactModel(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        about: (json['about'] as String?) ?? 'Hey there! I am using Namma Chat',
        isOnline: (json['isOnline'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'about': about,
        'isOnline': isOnline,
      };
}
