import 'dart:convert';

import 'package:namma_chat/core/error/exceptions.dart';
import 'package:namma_chat/features/contacts/data/models/contact_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class ContactsDataSource {
  Future<List<ContactModel>> getContacts();
  Future<ContactModel> addContact({required String name, required String email});
  Future<ContactModel> updateContact({
    required String id,
    required String name,
    required String email,
    required String about,
  });
  Future<void> deleteContact(String id);
}

class ContactsLocalDataSourceImpl implements ContactsDataSource {
  ContactsLocalDataSourceImpl(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'contacts_v1';

  static const _seed = [
    ContactModel(id: 'c1', name: 'Amma', email: 'amma@namma.app', about: 'Busy illa, call pannu', isOnline: true),
    ContactModel(id: 'c2', name: 'Priya', email: 'priya@namma.app', about: 'UI designer', isOnline: true),
    ContactModel(id: 'c3', name: 'Arun Kumar', email: 'arun@namma.app', about: 'At work'),
    ContactModel(id: 'c4', name: 'Divya', email: 'divya@namma.app', about: 'Learning Flutter', isOnline: true),
    ContactModel(id: 'c5', name: 'Karthik', email: 'karthik@namma.app', about: 'Code. Eat. Repeat.'),
    ContactModel(id: 'c6', name: 'Meena', email: 'meena@namma.app', about: 'Available'),
    ContactModel(id: 'c7', name: 'Ravi', email: 'ravi@namma.app', about: 'Sleeping'),
    ContactModel(id: 'c8', name: 'Sneha', email: 'sneha@namma.app', about: 'Hey there! I am using Namma Chat'),
  ];

  List<ContactModel> _read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return List.of(_seed);
    return (jsonDecode(raw) as List)
        .map((e) => ContactModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _save(List<ContactModel> list) async {
    await _prefs.setString(_key, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  @override
  Future<List<ContactModel>> getContacts() async {
    final list = _read()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  @override
  Future<ContactModel> addContact({required String name, required String email}) async {
    final list = _read();
    final key = email.trim().toLowerCase();
    if (list.any((c) => c.email.toLowerCase() == key)) {
      throw const CacheException('This email is already in your contacts.');
    }
    final contact = ContactModel(
      id: 'c${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      email: key,
    );
    await _save([...list, contact]);
    return contact;
  }

  @override
  Future<ContactModel> updateContact({
    required String id,
    required String name,
    required String email,
    required String about,
  }) async {
    final list = _read();
    final idx = list.indexWhere((c) => c.id == id);
    if (idx == -1) throw const CacheException('Contact not found.');
    final key = email.trim().toLowerCase();
    if (list.any((c) => c.id != id && c.email.toLowerCase() == key)) {
      throw const CacheException('This email is already in your contacts.');
    }
    final old = list[idx];
    final updated = ContactModel(
      id: old.id,
      name: name.trim(),
      email: key,
      about: about.trim(),
      isOnline: old.isOnline,
    );
    list[idx] = updated;
    await _save(list);
    return updated;
  }

  @override
  Future<void> deleteContact(String id) async {
    final list = _read();
    await _save(list.where((c) => c.id != id).toList());
  }
}
