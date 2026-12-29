import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_chat/core/services/crypto_service.dart';

void main() {
  final crypto = CryptoService();

  test('encrypt/decrypt round trip works', () async {
    final key = await crypto.deriveKey('ooty', 'c2');
    final cipher = await crypto.encryptText(key, 'Meet at 6pm near the lake');
    final plain = await crypto.decryptText(key, cipher);
    expect(plain, 'Meet at 6pm near the lake');
  });

  test('wrong key fails to decrypt and verify', () async {
    final key1 = await crypto.deriveKey('ooty', 'c2');
    final key2 = await crypto.deriveKey('chennai', 'c2');
    final cipher = await crypto.encryptText(key1, 'Hidden text');
    final verifier = await crypto.createVerifier(key1);

    expect(() => crypto.decryptText(key2, cipher), throwsA(anything));
    expect(await crypto.verifyKey(key1, verifier), isTrue);
    expect(await crypto.verifyKey(key2, verifier), isFalse);
  });

  test('tampered ciphertext fails authentication', () async {
    final key = await crypto.deriveKey('ooty', 'c2');
    final cipher = await crypto.encryptText(key, 'Secret message');
    final raw = Uint8List.fromList(base64Decode(cipher));
    raw[raw.length - 1] ^= 0xFF; // flip last byte in MAC
    final tampered = base64Encode(raw);

    expect(() => crypto.decryptText(key, tampered), throwsA(anything));
  });
}
