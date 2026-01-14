import 'dart:math';
import 'dart:typed_data';

import 'package:ed25519_edwards/ed25519_edwards.dart' as ed;

/// Ed25519 key pair for signing operations.
class Ed25519KeyPair {
  final Uint8List publicKey;
  final Uint8List privateKey;

  Ed25519KeyPair({required this.publicKey, required this.privateKey});
}

/// Generates a new Ed25519 key pair using secure random.
Ed25519KeyPair generateEd25519KeyPair() {
  final random = Random.secure();
  final seed = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    seed[i] = random.nextInt(256);
  }
  return generateEd25519KeyPairFromSeed(seed);
}

/// Generates an Ed25519 key pair from a 32-byte seed.
Ed25519KeyPair generateEd25519KeyPairFromSeed(Uint8List seed) {
  if (seed.length != 32) {
    throw ArgumentError('Ed25519 seed must be exactly 32 bytes');
  }

  final privateKey = ed.newKeyFromSeed(seed);
  final publicKey = ed.public(privateKey);

  return Ed25519KeyPair(
    publicKey: Uint8List.fromList(publicKey.bytes),
    privateKey: Uint8List.fromList(seed),
  );
}

/// Signs a message using Ed25519 private key (seed).
Uint8List signEd25519(Uint8List message, Uint8List privateKey) {
  final privKey = ed.newKeyFromSeed(privateKey);
  final signature = ed.sign(privKey, message);
  return Uint8List.fromList(signature);
}

/// Verifies an Ed25519 signature.
bool verifyEd25519(
  Uint8List message,
  Uint8List signature,
  Uint8List publicKey,
) {
  try {
    final pubKey = ed.PublicKey(publicKey);
    return ed.verify(pubKey, message, signature);
  } catch (_) {
    return false;
  }
}
