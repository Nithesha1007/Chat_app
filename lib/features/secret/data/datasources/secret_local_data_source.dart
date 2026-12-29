import 'dart:convert';

import 'package:namma_chat/core/error/exceptions.dart';
import 'package:namma_chat/core/services/crypto_service.dart';
import 'package:namma_chat/features/secret/domain/entities/secret_entities.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class SecretDataSource {
  Future<bool> isSetUp(String chatId);
  Future<SecretSession> setCodeWord(String chatId, String word);
  Future<SecretSession?> verify(String chatId, String word);
  Future<void> changeCodeWord({
    required String chatId,
    required String oldWord,
    required String newWord,
  });
  Future<void> remove(String chatId);
  Future<List<String>> listSetupChatIds();
  Future<List<SecretMessage>> getMessages(SecretSession session);
  Future<SecretMessage> send(
    SecretSession session,
    String text, {
    bool isMe = true,
  });
  Future<void> delete(SecretSession session, String id);
  Future<void> clear(SecretSession session);
}

class SecretLocalDataSourceImpl implements SecretDataSource {
  SecretLocalDataSourceImpl(this._prefs, this._crypto);

  final SharedPreferences _prefs;
  final CryptoService _crypto;

  static const _metaKey = 'secret_meta_v1';
  static String _msgsKey(String chatId) => 'secret_msgs_v1_$chatId';

  Map<String, dynamic> _readMeta() {
    final raw = _prefs.getString(_metaKey);
    if (raw == null) return {};
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> _saveMeta(Map<String, dynamic> meta) =>
      _prefs.setString(_metaKey, jsonEncode(meta));

  List<String> _readBlobs(String chatId) =>
      _prefs.getStringList(_msgsKey(chatId)) ?? const [];

  Future<void> _saveBlobs(String chatId, List<String> blobs) =>
      _prefs.setStringList(_msgsKey(chatId), blobs);

  @override
  Future<bool> isSetUp(String chatId) async =>
      _readMeta().containsKey(chatId);

  @override
  Future<List<String>> listSetupChatIds() async =>
      _readMeta().keys.toList();

  @override
  Future<SecretSession> setCodeWord(String chatId, String word) async {
    final key = await _crypto.deriveKey(word, chatId);
    final verifier = await _crypto.createVerifier(key);
    final meta = _readMeta();
    meta[chatId] = {
      'verifier': verifier,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };
    await _saveMeta(meta);
    return SecretSession(chatId: chatId, keyBytes: key);
  }

  @override
  Future<SecretSession?> verify(String chatId, String word) async {
    final meta = _readMeta();
    final record = meta[chatId];
    if (record is! Map) return null;
    final verifier = record['verifier'] as String?;
    if (verifier == null) return null;
    final key = await _crypto.deriveKey(word, chatId);
    final ok = await _crypto.verifyKey(key, verifier);
    return ok ? SecretSession(chatId: chatId, keyBytes: key) : null;
  }

  @override
  Future<void> changeCodeWord({
    required String chatId,
    required String oldWord,
    required String newWord,
  }) async {
    final oldSession = await verify(chatId, oldWord);
    if (oldSession == null) {
      throw const CacheException('Current code word is incorrect.');
    }
    final messages = await getMessages(oldSession);
    final newKey = await _crypto.deriveKey(newWord, chatId);
    final newVerifier = await _crypto.createVerifier(newKey);

    final reencrypted = <String>[];
    for (final m in messages) {
      final payload = jsonEncode({
        'id': m.id,
        'text': m.text,
        'time': m.time.toUtc().toIso8601String(),
        'isMe': m.isMe,
      });
      reencrypted.add(await _crypto.encryptText(newKey, payload));
    }
    await _saveBlobs(chatId, reencrypted);

    final meta = _readMeta();
    meta[chatId] = {
      'verifier': newVerifier,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };
    await _saveMeta(meta);
  }

  @override
  Future<void> remove(String chatId) async {
    final meta = _readMeta();
    meta.remove(chatId);
    await _saveMeta(meta);
    await _prefs.remove(_msgsKey(chatId));
  }

  @override
  Future<List<SecretMessage>> getMessages(SecretSession session) async {
    final blobs = _readBlobs(session.chatId);
    final out = <SecretMessage>[];
    for (final b in blobs) {
      try {
        final plain = await _crypto.decryptText(session.keyBytes, b);
        final json = Map<String, dynamic>.from(jsonDecode(plain) as Map);
        out.add(SecretMessage(
          id: json['id'] as String,
          text: json['text'] as String,
          time: DateTime.parse(json['time'] as String).toLocal(),
          isMe: json['isMe'] as bool,
        ));
      } catch (_) {
        // Ignore blobs that fail decryption.
      }
    }
    return out;
  }

  @override
  Future<SecretMessage> send(
    SecretSession session,
    String text, {
    bool isMe = true,
  }) async {
    final msg = SecretMessage(
      id: 'sm_${DateTime.now().microsecondsSinceEpoch}',
      text: text,
      time: DateTime.now(),
      isMe: isMe,
    );
    final payload = jsonEncode({
      'id': msg.id,
      'text': msg.text,
      'time': msg.time.toUtc().toIso8601String(),
      'isMe': msg.isMe,
    });
    final blob = await _crypto.encryptText(session.keyBytes, payload);
    final blobs = List<String>.of(_readBlobs(session.chatId))..add(blob);
    await _saveBlobs(session.chatId, blobs);
    return msg;
  }

  @override
  Future<void> delete(SecretSession session, String id) async {
    final blobs = _readBlobs(session.chatId);
    final kept = <String>[];
    for (final b in blobs) {
      try {
        final plain = await _crypto.decryptText(session.keyBytes, b);
        final json = Map<String, dynamic>.from(jsonDecode(plain) as Map);
        if (json['id'] != id) kept.add(b);
      } catch (_) {}
    }
    await _saveBlobs(session.chatId, kept);
  }

  @override
  Future<void> clear(SecretSession session) =>
      _prefs.remove(_msgsKey(session.chatId));
}
