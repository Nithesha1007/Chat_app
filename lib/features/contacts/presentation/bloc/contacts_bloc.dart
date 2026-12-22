import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/chat/domain/usecases/chat_usecases.dart';
import 'package:namma_chat/features/contacts/domain/entities/contact_entity.dart';
import 'package:namma_chat/features/contacts/domain/usecases/contacts_usecases.dart';

// ---------- events ----------
sealed class ContactsEvent extends Equatable {
  const ContactsEvent();
  @override
  List<Object?> get props => [];
}

class ContactsStarted extends ContactsEvent {
  const ContactsStarted();
}

class ContactsSearchChanged extends ContactsEvent {
  const ContactsSearchChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

class ContactAdded extends ContactsEvent {
  const ContactAdded({required this.name, required this.email});
  final String name;
  final String email;
  @override
  List<Object?> get props => [name, email];
}

class ContactUpdated extends ContactsEvent {
  const ContactUpdated({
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

class ContactDeleted extends ContactsEvent {
  const ContactDeleted(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class ContactBlockToggled extends ContactsEvent {
  const ContactBlockToggled({required this.contact, required this.block});
  final ContactEntity contact;
  final bool block;
  @override
  List<Object?> get props => [contact, block];
}

/// "Message" button on a contact -> open (or create) the chat.
class ContactChatRequested extends ContactsEvent {
  const ContactChatRequested(this.contact);
  final ContactEntity contact;
  @override
  List<Object?> get props => [contact];
}

/// UI has navigated to the chat, clear the one-time signal.
class ContactChatOpened extends ContactsEvent {
  const ContactChatOpened();
}

// ---------- state ----------
enum ContactsStatus { loading, success, failure }

class ContactsState extends Equatable {
  const ContactsState({
    this.status = ContactsStatus.loading,
    this.contacts = const [],
    this.query = '',
    this.errorMessage,
    this.startedConversationId,
    this.chatRefreshTick = 0,
  });

  final ContactsStatus status;
  final List<ContactEntity> contacts;
  final String query;
  final String? errorMessage;
  final String? startedConversationId;
  final int chatRefreshTick;

  List<ContactEntity> get visible {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return contacts;
    return contacts
        .where((c) => c.name.toLowerCase().contains(q) || c.email.toLowerCase().contains(q))
        .toList();
  }

  ContactsState copyWith({
    ContactsStatus? status,
    List<ContactEntity>? contacts,
    String? query,
    String? errorMessage,
    bool clearError = false,
    String? startedConversationId,
    bool clearStarted = false,
    int? chatRefreshTick,
  }) =>
      ContactsState(
        status: status ?? this.status,
        contacts: contacts ?? this.contacts,
        query: query ?? this.query,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        startedConversationId:
            clearStarted ? null : (startedConversationId ?? this.startedConversationId),
        chatRefreshTick: chatRefreshTick ?? this.chatRefreshTick,
      );

  @override
  List<Object?> get props => [
        status,
        contacts,
        query,
        errorMessage,
        startedConversationId,
        chatRefreshTick,
      ];
}

// ---------- bloc ----------
class ContactsBloc extends Bloc<ContactsEvent, ContactsState> {
  ContactsBloc({
    required GetContacts getContacts,
    required AddContact addContact,
    required UpdateContact updateContact,
    required DeleteContact deleteContact,
    required StartConversation startConversation,
    required RenameConversationByContact renameConversationByContact,
    required ToggleBlock toggleBlock,
  })  : _getContacts = getContacts,
        _addContact = addContact,
        _updateContact = updateContact,
        _deleteContact = deleteContact,
        _startConversation = startConversation,
        _renameConversationByContact = renameConversationByContact,
        _toggleBlock = toggleBlock,
        super(const ContactsState()) {
    on<ContactsStarted>(_onStarted);
    on<ContactsSearchChanged>((e, emit) => emit(state.copyWith(query: e.query)));
    on<ContactAdded>(_onAdded);
    on<ContactUpdated>(_onUpdated);
    on<ContactDeleted>(_onDeleted);
    on<ContactBlockToggled>(_onBlockToggled);
    on<ContactChatRequested>(_onChatRequested);
    on<ContactChatOpened>((e, emit) => emit(state.copyWith(clearStarted: true)));
  }

  final GetContacts _getContacts;
  final AddContact _addContact;
  final UpdateContact _updateContact;
  final DeleteContact _deleteContact;
  final StartConversation _startConversation;
  final RenameConversationByContact _renameConversationByContact;
  final ToggleBlock _toggleBlock;

  Future<void> _load(Emitter<ContactsState> emit) async {
    final result = await _getContacts(const NoParams());
    emit(result.fold(
      (f) => state.copyWith(status: ContactsStatus.failure, errorMessage: f.message),
      (list) => state.copyWith(status: ContactsStatus.success, contacts: list),
    ));
  }

  Future<void> _onStarted(ContactsStarted e, Emitter<ContactsState> emit) => _load(emit);

  Future<void> _onAdded(ContactAdded e, Emitter<ContactsState> emit) async {
    emit(state.copyWith(clearError: true));
    final result = await _addContact(AddContactParams(name: e.name, email: e.email));
    await result.fold(
      (f) async => emit(state.copyWith(errorMessage: f.message)),
      (_) => _load(emit),
    );
  }

  Future<void> _onUpdated(ContactUpdated e, Emitter<ContactsState> emit) async {
    emit(state.copyWith(clearError: true));
    final result = await _updateContact(UpdateContactParams(
      id: e.id,
      name: e.name,
      email: e.email,
      about: e.about,
    ));
    await result.fold(
      (f) async => emit(state.copyWith(errorMessage: f.message)),
      (updated) async {
        await _renameConversationByContact(
          RenameConversationByContactParams(contactId: updated.id, name: updated.name),
        );
        await _load(emit);
        emit(state.copyWith(chatRefreshTick: state.chatRefreshTick + 1));
      },
    );
  }

  Future<void> _onDeleted(ContactDeleted e, Emitter<ContactsState> emit) async {
    emit(state.copyWith(clearError: true));
    final result = await _deleteContact(IdParams(e.id));
    await result.fold(
      (f) async => emit(state.copyWith(errorMessage: f.message)),
      (_) => _load(emit),
    );
  }

  Future<void> _onBlockToggled(
    ContactBlockToggled e,
    Emitter<ContactsState> emit,
  ) async {
    emit(state.copyWith(clearError: true));
    final convResult = await _startConversation(StartConversationParams(
      contactId: e.contact.id,
      name: e.contact.name,
      isOnline: e.contact.isOnline,
    ));
    await convResult.fold(
      (f) async => emit(state.copyWith(errorMessage: f.message)),
      (conv) async {
        if (conv.isBlocked != e.block) {
          final toggleResult = await _toggleBlock(IdParams(conv.id));
          toggleResult.fold(
            (f) => emit(state.copyWith(errorMessage: f.message)),
            (_) => emit(state.copyWith(chatRefreshTick: state.chatRefreshTick + 1)),
          );
        } else {
          emit(state.copyWith(chatRefreshTick: state.chatRefreshTick + 1));
        }
      },
    );
  }

  Future<void> _onChatRequested(
    ContactChatRequested e,
    Emitter<ContactsState> emit,
  ) async {
    final result = await _startConversation(StartConversationParams(
      contactId: e.contact.id,
      name: e.contact.name,
      isOnline: e.contact.isOnline,
    ));
    result.fold(
      (f) => emit(state.copyWith(errorMessage: f.message)),
      (conversation) => emit(state.copyWith(startedConversationId: conversation.id)),
    );
  }
}
