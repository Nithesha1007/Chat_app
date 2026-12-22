import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/utils/guard.dart';
import 'package:namma_chat/features/contacts/data/datasources/contacts_local_data_source.dart';
import 'package:namma_chat/features/contacts/domain/entities/contact_entity.dart';
import 'package:namma_chat/features/contacts/domain/repositories/contacts_repository.dart';

class ContactsRepositoryImpl implements ContactsRepository {
  ContactsRepositoryImpl(this._dataSource);
  final ContactsDataSource _dataSource;

  @override
  Future<Either<Failure, List<ContactEntity>>> getContacts() =>
      guard<List<ContactEntity>>(() => _dataSource.getContacts());

  @override
  Future<Either<Failure, ContactEntity>> addContact({
    required String name,
    required String email,
  }) =>
      guard<ContactEntity>(() => _dataSource.addContact(name: name, email: email));

  @override
  Future<Either<Failure, ContactEntity>> updateContact({
    required String id,
    required String name,
    required String email,
    required String about,
  }) =>
      guard<ContactEntity>(() => _dataSource.updateContact(
            id: id,
            name: name,
            email: email,
            about: about,
          ));

  @override
  Future<Either<Failure, void>> deleteContact(String id) =>
      guard(() => _dataSource.deleteContact(id));
}
