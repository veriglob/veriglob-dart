import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// AES-256-GCM encryption result containing all components needed for decryption.
class EncryptedData {
  final Uint8List salt;
  final Uint8List nonce;
  final Uint8List ciphertext;

  EncryptedData({
    required this.salt,
    required this.nonce,
    required this.ciphertext,
  });

  Map<String, dynamic> toJson() => {
    'salt': base64Encode(salt),
    'nonce': base64Encode(nonce),
    'ciphertext': base64Encode(ciphertext),
  };

  factory EncryptedData.fromJson(Map<String, dynamic> json) => EncryptedData(
    salt: base64Decode(json['salt'] as String),
    nonce: base64Decode(json['nonce'] as String),
    ciphertext: base64Decode(json['ciphertext'] as String),
  );
}

/// Encrypts data using AES-256-GCM.
///
/// [plaintext] - The data to encrypt.
/// [key] - The 32-byte encryption key.
/// [nonce] - Optional 12-byte nonce (generated if not provided).
Uint8List encryptAesGcm(
  Uint8List plaintext,
  Uint8List key, [
  Uint8List? nonce,
]) {
  if (key.length != 32) {
    throw ArgumentError('AES-256 key must be 32 bytes');
  }

  nonce ??= _generateNonce();
  if (nonce.length != 12) {
    throw ArgumentError('GCM nonce must be 12 bytes');
  }

  final cipher = GCMBlockCipher(AESEngine());
  final params = AEADParameters(
    KeyParameter(key),
    128, // Tag length in bits
    nonce,
    Uint8List(0), // Associated data
  );

  cipher.init(true, params);

  final ciphertext = Uint8List(cipher.getOutputSize(plaintext.length));
  final len = cipher.processBytes(
    plaintext,
    0,
    plaintext.length,
    ciphertext,
    0,
  );
  cipher.doFinal(ciphertext, len);

  return ciphertext;
}

/// Decrypts data using AES-256-GCM.
///
/// [ciphertext] - The encrypted data (including authentication tag).
/// [key] - The 32-byte decryption key.
/// [nonce] - The 12-byte nonce used during encryption.
Uint8List decryptAesGcm(Uint8List ciphertext, Uint8List key, Uint8List nonce) {
  if (key.length != 32) {
    throw ArgumentError('AES-256 key must be 32 bytes');
  }
  if (nonce.length != 12) {
    throw ArgumentError('GCM nonce must be 12 bytes');
  }

  final cipher = GCMBlockCipher(AESEngine());
  final params = AEADParameters(
    KeyParameter(key),
    128, // Tag length in bits
    nonce,
    Uint8List(0), // Associated data
  );

  cipher.init(false, params);

  final plaintext = Uint8List(cipher.getOutputSize(ciphertext.length));
  final len = cipher.processBytes(
    ciphertext,
    0,
    ciphertext.length,
    plaintext,
    0,
  );
  cipher.doFinal(plaintext, len);

  return plaintext;
}

/// Generates a random 12-byte nonce for GCM mode.
Uint8List _generateNonce() {
  final random = Random.secure();
  return Uint8List.fromList(List.generate(12, (_) => random.nextInt(256)));
}

/// Generates a random byte array of the specified length.
Uint8List generateRandomBytes(int length) {
  final random = Random.secure();
  return Uint8List.fromList(List.generate(length, (_) => random.nextInt(256)));
}
