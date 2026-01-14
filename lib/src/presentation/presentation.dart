import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../crypto/ed25519.dart';
import '../utils/uuid.dart';

/// Default presentation expiration: 15 minutes.
const Duration defaultPresentationExpiration = Duration(minutes: 15);

/// Verifiable Presentation containing one or more VCs.
class VerifiablePresentation {
  final List<String> context;
  final List<String> type;
  final String? id;
  final String holder;
  final List<String> verifiableCredential;

  VerifiablePresentation({
    required this.context,
    required this.type,
    this.id,
    required this.holder,
    required this.verifiableCredential,
  });

  Map<String, dynamic> toJson() => {
        '@context': context,
        'type': type,
        if (id != null) 'id': id,
        'holder': holder,
        'verifiableCredential': verifiableCredential,
      };

  factory VerifiablePresentation.fromJson(Map<String, dynamic> json) =>
      VerifiablePresentation(
        context: (json['@context'] as List).cast<String>(),
        type: (json['type'] as List).cast<String>(),
        id: json['id'] as String?,
        holder: json['holder'] as String,
        verifiableCredential:
            (json['verifiableCredential'] as List).cast<String>(),
      );
}

/// Verifiable Presentation claims (token payload).
class VPClaims {
  final String issuer;
  final String subject;
  final String audience;
  final String nonce;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final VerifiablePresentation vp;

  VPClaims({
    required this.issuer,
    required this.subject,
    required this.audience,
    required this.nonce,
    required this.issuedAt,
    required this.expiresAt,
    required this.vp,
  });

  Map<String, dynamic> toJson() => {
        'iss': issuer,
        'sub': subject,
        'aud': audience,
        'nonce': nonce,
        'iat': issuedAt.toIso8601String(),
        'exp': expiresAt.toIso8601String(),
        'vp': vp.toJson(),
      };

  factory VPClaims.fromJson(Map<String, dynamic> json) => VPClaims(
        issuer: json['iss'] as String,
        subject: json['sub'] as String,
        audience: json['aud'] as String,
        nonce: json['nonce'] as String,
        issuedAt: DateTime.parse(json['iat'] as String),
        expiresAt: DateTime.parse(json['exp'] as String),
        vp: VerifiablePresentation.fromJson(json['vp'] as Map<String, dynamic>),
      );
}

/// Creates a signed Verifiable Presentation.
///
/// [holderDid] - The DID of the holder.
/// [holderPrivateKey] - The holder's Ed25519 private key.
/// [credentials] - List of VC tokens to include.
/// [audience] - The verifier's DID.
/// [nonce] - Challenge nonce from the verifier.
String createPresentation(
  String holderDid,
  Uint8List holderPrivateKey,
  List<String> credentials,
  String audience,
  String nonce,
) {
  if (credentials.isEmpty) {
    throw ArgumentError('At least one credential is required');
  }

  final now = DateTime.now().toUtc();
  final presentationId = generateUrnUuid();

  final vp = VerifiablePresentation(
    context: ['https://www.w3.org/2018/credentials/v1'],
    type: ['VerifiablePresentation'],
    id: presentationId,
    holder: holderDid,
    verifiableCredential: credentials,
  );

  final claims = VPClaims(
    issuer: holderDid,
    subject: holderDid,
    audience: audience,
    nonce: nonce,
    issuedAt: now,
    expiresAt: now.add(defaultPresentationExpiration),
    vp: vp,
  );

  return _signToken(claims.toJson(), holderPrivateKey);
}

/// Verifies a Verifiable Presentation token and returns the claims.
///
/// [token] - The signed VP token.
/// [holderPublicKey] - The holder's Ed25519 public key.
/// [expectedAudience] - Expected verifier DID (optional).
/// [expectedNonce] - Expected challenge nonce (optional).
VPClaims verifyPresentation(
  String token,
  Uint8List holderPublicKey, {
  String? expectedAudience,
  String? expectedNonce,
}) {
  final parts = token.split('.');
  if (parts.length != 2) {
    throw PresentationVerificationException('Invalid token format');
  }

  final payloadJson = _base64UrlDecode(parts[0]);
  final signature = _base64UrlDecodeBytes(parts[1]);

  // Verify signature
  final payloadBytes = utf8.encode(payloadJson);
  if (!verifyEd25519(
      Uint8List.fromList(payloadBytes), signature, holderPublicKey)) {
    throw PresentationVerificationException('Invalid signature');
  }

  final payload = jsonDecode(payloadJson) as Map<String, dynamic>;
  final claims = VPClaims.fromJson(payload);

  // Verify audience if provided
  if (expectedAudience != null && claims.audience != expectedAudience) {
    throw PresentationVerificationException('Audience mismatch');
  }

  // Verify nonce if provided
  if (expectedNonce != null && claims.nonce != expectedNonce) {
    throw PresentationVerificationException('Nonce mismatch');
  }

  // Check expiration
  if (DateTime.now().toUtc().isAfter(claims.expiresAt)) {
    throw PresentationVerificationException('Presentation expired');
  }

  return claims;
}

/// Generates a random nonce for challenge-response.
String generateNonce() {
  final random = Random.secure();
  final bytes = Uint8List.fromList(List.generate(32, (_) => random.nextInt(256)));
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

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

/// Exception thrown when presentation verification fails.
class PresentationVerificationException implements Exception {
  final String message;
  PresentationVerificationException(this.message);

  @override
  String toString() => 'PresentationVerificationException: $message';
}
