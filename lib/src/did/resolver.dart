import 'dart:typed_data';

import '../utils/base58.dart';

/// Multicodec prefix for Ed25519 public key (0xed01).
final Uint8List _ed25519Multicodec = Uint8List.fromList([0xed, 0x01]);

/// Exception thrown when DID resolution fails.
class DIDResolutionException implements Exception {
  final String message;
  DIDResolutionException(this.message);

  @override
  String toString() => 'DIDResolutionException: $message';
}

/// Resolves DIDs to their public keys.
class Resolver {
  /// Resolves a DID to its public key.
  ///
  /// Currently supports: did:key
  Uint8List resolve(String did) {
    final parts = did.split(':');
    if (parts.length < 3) {
      throw DIDResolutionException('Invalid DID format');
    }

    if (parts[0] != 'did') {
      throw DIDResolutionException('Invalid DID format');
    }

    final method = parts[1];
    switch (method) {
      case 'key':
        return _resolveKey(parts[2]);
      default:
        throw DIDResolutionException('Unsupported DID method: $method');
    }
  }

  /// Resolves a did:key identifier to its public key.
  Uint8List _resolveKey(String identifier) {
    // did:key uses multibase encoding with 'z' prefix (base58btc)
    if (identifier.isEmpty || identifier[0] != 'z') {
      throw DIDResolutionException('Invalid did:key identifier');
    }

    // Decode base58 (skip the 'z' prefix)
    final Uint8List decoded;
    try {
      decoded = Base58.decode(identifier.substring(1));
    } catch (e) {
      throw DIDResolutionException('Invalid base58 encoding: $e');
    }

    // Check multicodec prefix (0xed01 for Ed25519)
    if (decoded.length < 2) {
      throw DIDResolutionException('Invalid multicodec prefix');
    }

    if (decoded[0] != _ed25519Multicodec[0] ||
        decoded[1] != _ed25519Multicodec[1]) {
      throw DIDResolutionException('Invalid multicodec prefix');
    }

    // Extract public key (skip the 2-byte multicodec prefix)
    final publicKeyBytes = decoded.sublist(2);

    if (publicKeyBytes.length != 32) {
      throw DIDResolutionException(
        'Invalid public key length: ${publicKeyBytes.length}',
      );
    }

    return publicKeyBytes;
  }
}

/// Convenience function that creates a resolver and resolves a DID.
Uint8List resolveDID(String did) => Resolver().resolve(did);
