import 'dart:typed_data';

import 'package:veriglob/veriglob.dart';

void main() {
  // Generate Ed25519 key pair
  final keyPair = generateEd25519KeyPair();
  print('Generated key pair');
  print('Public key: ${keyPair.publicKey.length} bytes');

  // Create DID from public key
  final did = createDIDKey(keyPair.publicKey);
  print('DID: ${did.did}');

  // Issue a credential
  final subject = IdentitySubject(
    id: did.did,
    givenName: 'John',
    familyName: 'Doe',
    dateOfBirth: '1990-01-15',
    nationality: 'US',
  );

  final vcToken = issueVC(
    did.did,
    did.did,
    keyPair.privateKey,
    subject,
    credentialId: generateCredentialId(),
  );
  print('Issued VC token: ${vcToken.substring(0, 50)}...');

  // Verify the credential
  final claims = verifyVC(vcToken, keyPair.publicKey);
  print('Verified! Issuer: ${claims.issuer}');
  print('Subject: ${claims.vc.credentialSubject}');

  // Create a presentation
  final nonce = generateNonce();
  final vpToken = createPresentation(
    did.did,
    keyPair.privateKey,
    [vcToken],
    'did:key:verifier123',
    nonce,
  );
  print('Created presentation token');

  // Verify presentation
  final vpClaims = verifyPresentation(
    vpToken,
    keyPair.publicKey,
    expectedNonce: nonce,
  );
  print('Verified presentation! Holder: ${vpClaims.vp.holder}');

  // Derive keys from mnemonic
  const mnemonic =
      'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';
  final derivedKeys = deriveKeysFromMnemonic(mnemonic);
  final derivedDid = createDIDKey(derivedKeys.publicKey);
  print('Derived DID from mnemonic: ${derivedDid.did}');
}
