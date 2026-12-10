import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

class AuthSecurity {
  const AuthSecurity._();

  static const int pbkdf2Iterations = 12000;

  static String generateSaltHex([int byteLength = 16]) {
    final safeLength = byteLength < 8 ? 8 : byteLength;
    final random = _createSecureRandom();
    final buffer = StringBuffer();
    for (int i = 0; i < safeLength; i++) {
      final byte = random.nextInt(256);
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static Random _createSecureRandom() {
    try {
      return Random.secure();
    } catch (_) {
      return Random();
    }
  }

  static String hashPasswordPbkdf2({
    required String password,
    required String saltHex,
    int iterations = pbkdf2Iterations,
  }) {
    final passwordBytes = utf8.encode(password);
    final saltBytes = _decodeSaltBytes(saltHex);
    final effectiveIterations = iterations < 1 ? 1 : iterations;

    final firstInput = Uint8List(saltBytes.length + 4);
    firstInput.setRange(0, saltBytes.length, saltBytes);
    firstInput[saltBytes.length] = 0;
    firstInput[saltBytes.length + 1] = 0;
    firstInput[saltBytes.length + 2] = 0;
    firstInput[saltBytes.length + 3] = 1;

    final hmac = Hmac(sha256, passwordBytes);
    List<int> u = hmac.convert(firstInput).bytes;
    final derived = List<int>.from(u);

    for (int i = 1; i < effectiveIterations; i++) {
      u = hmac.convert(u).bytes;
      for (int k = 0; k < derived.length; k++) {
        derived[k] ^= u[k];
      }
    }

    final out = StringBuffer();
    for (final byte in derived) {
      out.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return out.toString();
  }

  static bool verifyPassword({
    required String password,
    required String saltHex,
    required String expectedHashHex,
    int iterations = pbkdf2Iterations,
  }) {
    final expected = expectedHashHex.trim().toLowerCase();
    if (expected.isEmpty) return false;

    final candidate = hashPasswordPbkdf2(
      password: password,
      saltHex: saltHex,
      iterations: iterations,
    ).toLowerCase();

    int diff = candidate.length ^ expected.length;
    final minLen =
        candidate.length < expected.length ? candidate.length : expected.length;
    for (int i = 0; i < minLen; i++) {
      diff |= candidate.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return candidate.length == expected.length && diff == 0;
  }

  static String? validatePasswordStrength(String password) {
    final trimmed = password.trim();
    if (trimmed.length < 8) {
      return 'La contrasena debe tener al menos 8 caracteres.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(trimmed)) {
      return 'La contrasena debe incluir al menos una letra.';
    }
    if (!RegExp(r'\d').hasMatch(trimmed)) {
      return 'La contrasena debe incluir al menos un numero.';
    }
    return null;
  }

  static List<int> _decodeSaltBytes(String saltHex) {
    final cleaned = saltHex.trim().toLowerCase();
    if (cleaned.isEmpty) {
      return utf8.encode('equiaprende_default_salt');
    }
    final isHex =
        cleaned.length.isEven && RegExp(r'^[0-9a-f]+$').hasMatch(cleaned);
    if (!isHex) {
      return utf8.encode(cleaned);
    }
    final bytes = <int>[];
    for (int i = 0; i < cleaned.length; i += 2) {
      final pair = cleaned.substring(i, i + 2);
      bytes.add(int.parse(pair, radix: 16));
    }
    return bytes;
  }
}
