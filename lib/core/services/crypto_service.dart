import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

class _DeriveArgs {
  const _DeriveArgs(this.word, this.chatId);
  final String word;
  final String chatId;
}

Future<Uint8List> _deriveKeyInIsolate(_DeriveArgs args) async {
  final pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 100000,
    bits: 256,
  );
  // With Firebase, chatId must be identical on both phones (e.g. sorted user ids).
  final salt = utf8.encode('namma-secret-v1:${args.chatId}');
  final secretKey = await pbkdf2.deriveKeyFromPassword(
    password: args.word,
    nonce: salt,
  );
  final bytes = await secretKey.extractBytes();
  return Uint8List.fromList(bytes);
}

class CryptoService {
  static const String _verifierPlaintext = 'namma-secret-ok';
  final AesGcm _aes = AesGcm.with256bits();

  /// Derives a 256-bit key in a background isolate so the UI never freezes.
  /// With Firebase, [chatId] must be identical on both phones (e.g. sorted user ids).
  Future<Uint8List> deriveKey(String word, String chatId) =>
      compute(_deriveKeyInIsolate, _DeriveArgs(word, chatId));

  Future<String> encryptText(Uint8List keyBytes, String plainText) async {
    final secretKey = SecretKey(keyBytes);
    final box = await _aes.encryptString(
      plainText,
      secretKey: secretKey,
    );
    return base64Encode(box.concatenation());
  }

  Future<String> decryptText(Uint8List keyBytes, String encoded) async {
    final bytes = base64Decode(encoded);
    final box = SecretBox.fromConcatenation(
      bytes,
      nonceLength: 12,
      macLength: 16,
    );
    return _aes.decryptString(box, secretKey: SecretKey(keyBytes));
  }

  Future<String> createVerifier(Uint8List keyBytes) =>
      encryptText(keyBytes, _verifierPlaintext);

  Future<bool> verifyKey(Uint8List keyBytes, String verifier) async {
    try {
      final plain = await decryptText(keyBytes, verifier);
      return plain == _verifierPlaintext;
    } catch (_) {
      return false;
    }
  }
}
