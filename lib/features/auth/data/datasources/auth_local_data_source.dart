import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:namma_chat/core/error/exceptions.dart';
import 'package:namma_chat/features/auth/data/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phase 1 data source: accounts are stored on the device so the app runs
/// without any backend. In Phase 1.5 / 2 create `AuthFirebaseDataSource`
/// with the same interface and swap it in `injection_container.dart`.
abstract class AuthLocalDataSource {
  Future<UserModel> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<UserModel> login({required String email, required String password});

  Future<UserModel?> getCurrentUser();

  Future<UserModel> updateProfile({
    required String name,
    String? username,
    required String bio,
    required String phone,
    String? photoPath,
  });

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<void> deleteAccount(String password);

  Future<void> logout();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  AuthLocalDataSourceImpl(this._prefs);

  final SharedPreferences _prefs;
  static const _usersKey = 'auth_users';
  static const _sessionKey = 'auth_session_email';

  Map<String, dynamic> _readUsers() {
    final raw = _prefs.getString(_usersKey);
    if (raw == null) return {};
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  String _hash(String value) => sha256.convert(utf8.encode(value)).toString();

  @override
  Future<UserModel> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final users = _readUsers();
    final key = email.toLowerCase();

    if (users.containsKey(key)) {
      throw const AuthException('An account with this email already exists.');
    }

    final user = UserModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      email: key,
    );
    users[key] = {...user.toJson(), 'passwordHash': _hash(password)};
    await _prefs.setString(_usersKey, jsonEncode(users));
    await _prefs.setString(_sessionKey, key);
    return user;
  }

  @override
  Future<UserModel> login({required String email, required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final key = email.toLowerCase();
    final record = _readUsers()[key];

    if (record == null || (record as Map)['passwordHash'] != _hash(password)) {
      throw const AuthException('Invalid email or password.');
    }

    await _prefs.setString(_sessionKey, key);
    return UserModel.fromJson(Map<String, dynamic>.from(record));
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final email = _prefs.getString(_sessionKey);
    if (email == null) return null;
    final record = _readUsers()[email];
    if (record == null) return null;
    return UserModel.fromJson(Map<String, dynamic>.from(record as Map));
  }

  @override
  Future<UserModel> updateProfile({
    required String name,
    String? username,
    required String bio,
    required String phone,
    String? photoPath,
  }) async {
    final email = _prefs.getString(_sessionKey);
    final users = _readUsers();
    final record = email == null ? null : users[email];
    if (record == null) throw const AuthException('Please log in again.');

    final rawUsername = username?.trim().toLowerCase();
    final cleanUsername = (rawUsername == null || rawUsername.isEmpty) ? null : rawUsername;
    if (cleanUsername != null) {
      for (final entry in users.entries) {
        if (entry.key == email) continue;
        final other = (entry.value as Map)['username'] as String?;
        if (other != null && other.toLowerCase() == cleanUsername) {
          throw const AuthException('This username is already taken');
        }
      }
    }

    final updated = Map<String, dynamic>.from(record as Map)
      ..['name'] = name
      ..['username'] = cleanUsername
      ..['bio'] = bio
      ..['phone'] = phone
      ..['photoPath'] = photoPath;
    users[email!] = updated; // passwordHash stays untouched
    await _prefs.setString(_usersKey, jsonEncode(users));
    return UserModel.fromJson(updated);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final email = _prefs.getString(_sessionKey);
    final users = _readUsers();
    final record = email == null ? null : users[email];
    if (record == null) throw const AuthException('Please log in again.');

    final map = Map<String, dynamic>.from(record as Map);
    if (map['passwordHash'] != _hash(currentPassword)) {
      throw const AuthException('Current password is incorrect');
    }
    map['passwordHash'] = _hash(newPassword);
    users[email!] = map;
    await _prefs.setString(_usersKey, jsonEncode(users));
  }

  @override
  Future<void> deleteAccount(String password) async {
    final email = _prefs.getString(_sessionKey);
    final users = _readUsers();
    final record = email == null ? null : users[email];
    if (record == null) throw const AuthException('Please log in again.');

    final map = Map<String, dynamic>.from(record as Map);
    if (map['passwordHash'] != _hash(password)) {
      throw const AuthException('Password is incorrect.');
    }
    users.remove(email);
    await _prefs.setString(_usersKey, jsonEncode(users));
    await _prefs.remove(_sessionKey);
  }

  @override
  Future<void> logout() async {
    await _prefs.remove(_sessionKey);
  }
}
