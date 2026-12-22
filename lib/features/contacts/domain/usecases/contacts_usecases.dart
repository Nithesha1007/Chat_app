import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/contacts/domain/entities/contact_entity.dart';
import 'package:namma_chat/features/contacts/domain/repositories/contacts_repository.dart';

class GetContacts implements UseCase<List<ContactEntity>, NoParams> {
  GetContacts(this._repo);
  final ContactsRepository _repo;
  @override
  Future<Either<Failure, List<ContactEntity>>> call(NoParams p) => _repo.getContacts();
}

class AddContactParams extends Equatable {
  const AddContactParams({required this.name, required this.email});
  final String name;
  final String email;
  @override
  List<Object?> get props => [name, email];
}

class AddContact implements UseCase<ContactEntity, AddContactParams> {
  AddContact(this._repo);
  final ContactsRepository _repo;
  @override
  Future<Either<Failure, ContactEntity>> call(AddContactParams p) =>
      _repo.addContact(name: p.name, email: p.email);
}

class UpdateContactParams extends Equatable {
  const UpdateContactParams({
    required this.id,
    required this.name,
    required this.email,
    required this.about,
  });
  final String id;
  final String name;
  final String email;
  final String about;

  @override
  List<Object?> get props => [id, name, email, about];
}

class UpdateContact implements UseCase<ContactEntity, UpdateContactParams> {
  UpdateContact(this._repo);
  final ContactsRepository _repo;
  @override
  Future<Either<Failure, ContactEntity>> call(UpdateContactParams p) =>
      _repo.updateContact(id: p.id, name: p.name, email: p.email, about: p.about);
}

class DeleteContact implements UseCase<void, IdParams> {
  DeleteContact(this._repo);
  final ContactsRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.deleteContact(p.id);
}
