import 'dart:typed_data';

import '../utils/base58.dart';
import 'did_document.dart';

/// Multicodec prefix for Ed25519 public key (0xed01).
final Uint8List ed25519Multicodec = Uint8List.fromList([0xed, 0x01]);

/// Represents a did:key identifier with its associated document.
class DIDKey {
  final String did;
  final Uint8List publicKey;
  final DIDDocument didDocument;

  DIDKey({
    required this.did,
    required this.publicKey,
    required this.didDocument,
  });
}

/// Creates a did:key from an Ed25519 public key.
///
/// The did:key method encodes the public key directly in the DID identifier
/// using multibase (base58btc) encoding with the Ed25519 multicodec prefix.
DIDKey createDIDKey(Uint8List publicKey) {
  if (publicKey.length != 32) {
    throw ArgumentError('Ed25519 public key must be 32 bytes');
  }

  // 1. Prefix public key with multicodec
  final prefixedKey = Uint8List(ed25519Multicodec.length + publicKey.length);
  prefixedKey.setRange(0, ed25519Multicodec.length, ed25519Multicodec);
  prefixedKey.setRange(ed25519Multicodec.length, prefixedKey.length, publicKey);

  // 2. Multibase encode (base58btc with 'z' prefix)
  final encoded = 'z${Base58.encode(prefixedKey)}';

  // 3. Construct DID
  final did = 'did:key:$encoded';
  final vmId = '$did#key-1';

  // 4. Build DID Document
  final document = DIDDocument(
    context: ['https://www.w3.org/ns/did/v1'],
    id: did,
    verificationMethod: [
      VerificationMethod(
        id: vmId,
        type: 'Ed25519VerificationKey2018',
        controller: did,
        publicKeyBase58: Base58.encode(publicKey),
      ),
    ],
    authentication: [vmId],
    assertionMethod: [vmId],
  );

  return DIDKey(did: did, publicKey: publicKey, didDocument: document);
}
