import 'dart:convert';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/foundation.dart';

class EncryptionService {
  static const String _keyString = 'SueltitoAppSecretKey2025Bolivia1'; // 32 chars
  static const String _ivString = 'VectorInicial16c'; // 16 chars

  static final encrypt.Key _key = encrypt.Key.fromUtf8(_keyString);
  static final encrypt.IV _iv = encrypt.IV.fromUtf8(_ivString);

  static final encrypt.Encrypter _encrypter =
      encrypt.Encrypter(encrypt.AES(_key, mode: encrypt.AESMode.cbc));

  static String encryptJson(Map<String, dynamic> jsonMap) {
    final plain = jsonEncode(jsonMap);
    final encrypted = _encrypter.encrypt(plain, iv: _iv);
    return encrypted.base64;
  }

  static Map<String, dynamic> decryptToJson(String encryptedBase64) {
    try {
      final plain = _encrypter.decrypt64(encryptedBase64, iv: _iv);
      final obj = jsonDecode(plain);
      return obj is Map<String, dynamic> ? obj : <String, dynamic>{};
    } catch (e) {
      debugPrint('Decrypt error: $e');
      throw Exception('Clave incorrecta o datos corruptos');
    }
  }
}
