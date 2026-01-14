import 'dart:convert';
import 'dart:typed_data';

import '../crypto/ed25519.dart';
import 'claims.dart';
import 'subjects.dart';

/// Default credential expiration: 365 days.
const Duration defaultCredentialExpiration = Duration(days: 365);

/// Issues a Verifiable Credential as a signed token.
///
/// [issuerDid] - The DID of the issuer.
/// [subjectDid] - The DID of the subject.
/// [privateKey] - The issuer's Ed25519 private key (32-byte seed).
/// [subject] - The credential subject data.
/// [credentialId] - Optional credential ID for revocation tracking.
String issueVC(
  String issuerDid,
  String subjectDid,
  Uint8List privateKey,
  CredentialSubject subject, {
  String? credentialId,
}) {
  final now = DateTime.now().toUtc();
  final expiresAt = now.add(defaultCredentialExpiration);

  final vc = VerifiableCredential(
    id: credentialId,
    type: ['VerifiableCredential', subject.credentialType],
    credentialSubject: subject.toJson(),
    credentialStatus: credentialId != null
        ? CredentialStatus(id: credentialId, type: 'RevocationRegistry2024')
        : null,
  );

  final claims = VCClaims(
    issuer: issuerDid,
    subject: subjectDid,
    jti: credentialId,
    issuedAt: now,
    expiresAt: expiresAt,
    vc: vc,
  );

  return _signToken(claims.toJson(), privateKey);
}

/// Verifies a Verifiable Credential token and returns the claims.
///
/// [token] - The signed VC token.
/// [publicKey] - The issuer's Ed25519 public key.
///
/// Throws [VerificationException] if verification fails.
VCClaims verifyVC(String token, Uint8List publicKey) {
  final parts = token.split('.');
  if (parts.length != 2) {
    throw VerificationException('Invalid token format');
  }

  final payloadJson = _base64UrlDecode(parts[0]);
  final signature = _base64UrlDecodeBytes(parts[1]);

  // Verify signature
  final payloadBytes = utf8.encode(payloadJson);
  if (!verifyEd25519(Uint8List.fromList(payloadBytes), signature, publicKey)) {
    throw VerificationException('Invalid signature');
  }

  final payload = jsonDecode(payloadJson) as Map<String, dynamic>;
  final claims = VCClaims.fromJson(payload);

  // Check expiration
  if (DateTime.now().toUtc().isAfter(claims.expiresAt)) {
    throw VerificationException('Credential expired');
  }

  return claims;
}

/// Signs a payload and returns a token string.
String _signToken(Map<String, dynamic> payload, Uint8List privateKey) {
  final payloadJson = jsonEncode(payload);
  final payloadBytes = utf8.encode(payloadJson);
  final signature = signEd25519(Uint8List.fromList(payloadBytes), privateKey);

  final encodedPayload = _base64UrlEncode(payloadJson);
  final encodedSignature = _base64UrlEncodeBytes(signature);

  return '$encodedPayload.$encodedSignature';
}

String _base64UrlEncode(String input) {
  return base64Url.encode(utf8.encode(input)).replaceAll('=', '');
}

String _base64UrlEncodeBytes(Uint8List input) {
  return base64Url.encode(input).replaceAll('=', '');
}

String _base64UrlDecode(String input) {
  // Add padding if needed
  var padded = input;
  while (padded.length % 4 != 0) {
    padded += '=';
  }
  return utf8.decode(base64Url.decode(padded));
}

Uint8List _base64UrlDecodeBytes(String input) {
  var padded = input;
  while (padded.length % 4 != 0) {
    padded += '=';
  }
  return base64Url.decode(padded);
}

/// Exception thrown when credential verification fails.
class VerificationException implements Exception {
  final String message;
  VerificationException(this.message);

  @override
  String toString() => 'VerificationException: $message';
}
