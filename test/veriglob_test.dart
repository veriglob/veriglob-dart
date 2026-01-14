import 'dart:typed_data';

import 'package:veriglob/veriglob.dart';
import 'package:test/test.dart';

void main() {
  group('Ed25519 Crypto', () {
    test('generates key pair', () {
      final keyPair = generateEd25519KeyPair();
      expect(keyPair.publicKey.length, equals(32));
      expect(keyPair.privateKey.length, equals(32));
    });

    test('signs and verifies message', () {
      final keyPair = generateEd25519KeyPair();
      final message = Uint8List.fromList('Hello, World!'.codeUnits);
      final signature = signEd25519(message, keyPair.privateKey);
      expect(verifyEd25519(message, signature, keyPair.publicKey), isTrue);
    });

    test('derives keys from mnemonic deterministically', () {
      const mnemonic =
          'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';
      final keys1 = deriveKeysFromMnemonic(mnemonic);
      final keys2 = deriveKeysFromMnemonic(mnemonic);
      expect(keys1.publicKey, equals(keys2.publicKey));
      expect(keys1.privateKey, equals(keys2.privateKey));
    });
  });

  group('DID', () {
    test('creates did:key from public key', () {
      final keyPair = generateEd25519KeyPair();
      final did = createDIDKey(keyPair.publicKey);
      expect(did.did, startsWith('did:key:z'));
      expect(did.didDocument.id, equals(did.did));
    });

    test('resolves did:key to public key', () {
      final keyPair = generateEd25519KeyPair();
      final did = createDIDKey(keyPair.publicKey);
      final resolved = resolveDID(did.did);
      expect(resolved, equals(keyPair.publicKey));
    });
  });

  group('Verifiable Credentials', () {
    late Ed25519KeyPair issuerKeys;
    late DIDKey issuerDid;

    setUp(() {
      issuerKeys = generateEd25519KeyPair();
      issuerDid = createDIDKey(issuerKeys.publicKey);
    });

    test('issues and verifies identity credential', () {
      final subject = IdentitySubject(
        id: 'did:key:subject123',
        givenName: 'Alice',
        familyName: 'Smith',
        dateOfBirth: '1995-05-20',
      );

      final token = issueVC(
        issuerDid.did,
        'did:key:subject123',
        issuerKeys.privateKey,
        subject,
      );

      final claims = verifyVC(token, issuerKeys.publicKey);
      expect(claims.issuer, equals(issuerDid.did));
      expect(claims.vc.type, contains('IdentityCredential'));
    });

    test('rejects invalid signature', () {
      final subject = IdentitySubject(
        id: 'did:key:subject123',
        givenName: 'Bob',
        familyName: 'Jones',
        dateOfBirth: '1980-12-01',
      );

      final token = issueVC(
        issuerDid.did,
        'did:key:subject123',
        issuerKeys.privateKey,
        subject,
      );

      final wrongKeys = generateEd25519KeyPair();
      expect(
        () => verifyVC(token, wrongKeys.publicKey),
        throwsA(isA<VerificationException>()),
      );
    });
  });

  group('Presentations', () {
    test('creates and verifies presentation', () {
      final holderKeys = generateEd25519KeyPair();
      final holderDid = createDIDKey(holderKeys.publicKey);

      final subject = IdentitySubject(
        id: holderDid.did,
        givenName: 'Test',
        familyName: 'User',
        dateOfBirth: '2000-01-01',
      );

      final vcToken = issueVC(
        holderDid.did,
        holderDid.did,
        holderKeys.privateKey,
        subject,
      );

      final nonce = generateNonce();
      final vpToken = createPresentation(
        holderDid.did,
        holderKeys.privateKey,
        [vcToken],
        'did:key:verifier',
        nonce,
      );

      final claims = verifyPresentation(
        vpToken,
        holderKeys.publicKey,
        expectedAudience: 'did:key:verifier',
        expectedNonce: nonce,
      );

      expect(claims.vp.holder, equals(holderDid.did));
      expect(claims.vp.verifiableCredential.length, equals(1));
    });
  });

  group('Base58', () {
    test('encodes and decodes correctly', () {
      final input = Uint8List.fromList([0, 0, 1, 2, 3, 255]);
      final encoded = Base58.encode(input);
      final decoded = Base58.decode(encoded);
      expect(decoded, equals(input));
    });
  });

  group('Mnemonic Validation', () {
    test('accepts 12-word mnemonic', () {
      const mnemonic =
          'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';
      expect(validateMnemonic(mnemonic), isNull);
    });

    test('accepts 24-word mnemonic', () {
      const mnemonic =
          'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon art';
      expect(validateMnemonic(mnemonic), isNull);
    });

    test('rejects invalid word count', () {
      expect(validateMnemonic('one two three'), isNotNull);
    });
  });
}
