import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/features/contacts/domain/entities/contact_entity.dart';

abstract class ContactsRepository {
  Future<Either<Failure, List<ContactEntity>>> getContacts();

  Future<Either<Failure, ContactEntity>> addContact({
    required String name,
    required String email,
  });

  Future<Either<Failure, ContactEntity>> updateContact({
    required String id,
    required String name,
    required String email,
    required String about,
  });

  Future<Either<Failure, void>> deleteContact(String id);
}
