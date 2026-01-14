import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import 'ed25519.dart';

/// PBKDF2 configuration constants matching the Go implementation.
const int pbkdf2Iterations = 100000;
const int saltSize = 32;
const int keySize = 32;

/// Ed25519 seed derivation salt for domain separation.
const String ed25519SeedSalt = 'veriglob-ed25519-seed';

/// Derives a key using PBKDF2-HMAC-SHA256.
///
/// [password] - The password or mnemonic to derive from.
/// [salt] - Random salt bytes.
/// [iterations] - Number of PBKDF2 iterations (default: 100,000).
/// [keyLength] - Length of derived key in bytes (default: 32).
Uint8List pbkdf2Derive(
  String password,
  Uint8List salt, {
  int iterations = pbkdf2Iterations,
  int keyLength = keySize,
}) {
  final pbkdf2 = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64));
  pbkdf2.init(Pbkdf2Parameters(salt, iterations, keyLength));

  final passwordBytes = Uint8List.fromList(password.codeUnits);
  return pbkdf2.process(passwordBytes);
}

/// Derives Ed25519 keys from a BIP39 mnemonic phrase.
///
/// This provides deterministic key generation from the recovery phrase,
/// matching the Go implementation's behavior.
Ed25519KeyPair deriveKeysFromMnemonic(String mnemonic) {
  final validationError = validateMnemonic(mnemonic);
  if (validationError != null) {
    throw ArgumentError(validationError);
  }

  // Derive seed using PBKDF2 with domain-specific salt
  final saltBytes = Uint8List.fromList(ed25519SeedSalt.codeUnits);
  final seed = pbkdf2Derive(
    mnemonic,
    saltBytes,
    iterations: pbkdf2Iterations,
    keyLength: 32, // Ed25519 seed size
  );

  // Generate Ed25519 key pair from the derived seed
  return generateEd25519KeyPairFromSeed(seed);
}

/// Validates a BIP39 mnemonic phrase.
///
/// Returns null if valid, or an error message if invalid.
/// Accepts 12 or 24 word mnemonics.
String? validateMnemonic(String mnemonic) {
  if (mnemonic.isEmpty) {
    return 'Mnemonic cannot be empty';
  }

  final words = mnemonic.trim().split(RegExp(r'\s+'));
  final wordCount = words.length;

  if (wordCount != 12 && wordCount != 24) {
    return 'Mnemonic must be 12 or 24 words, got $wordCount';
  }

  return null;
}

/// Generates a random salt of the specified size.
Uint8List generateSalt([int size = saltSize]) {
  final random = SecureRandom('Fortuna');
  final seeds = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    seeds[i] = DateTime.now().microsecondsSinceEpoch % 256;
  }
  random.seed(KeyParameter(seeds));

  final salt = Uint8List(size);
  for (var i = 0; i < size; i++) {
    salt[i] = random.nextUint8();
  }
  return salt;
}
