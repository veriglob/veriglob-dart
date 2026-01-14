/// Credential status for revocation checking.
class CredentialStatus {
  final String id;
  final String type;

  CredentialStatus({required this.id, required this.type});

  Map<String, dynamic> toJson() => {'id': id, 'type': type};

  factory CredentialStatus.fromJson(Map<String, dynamic> json) =>
      CredentialStatus(
        id: json['id'] as String,
        type: json['type'] as String,
      );
}

/// Verifiable Credential payload.
class VerifiableCredential {
  final String? id;
  final List<String> type;
  final Map<String, dynamic> credentialSubject;
  final CredentialStatus? credentialStatus;

  VerifiableCredential({
    this.id,
    required this.type,
    required this.credentialSubject,
    this.credentialStatus,
  });

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'type': type,
        'credentialSubject': credentialSubject,
        if (credentialStatus != null)
          'credentialStatus': credentialStatus!.toJson(),
      };

  factory VerifiableCredential.fromJson(Map<String, dynamic> json) =>
      VerifiableCredential(
        id: json['id'] as String?,
        type: (json['type'] as List).cast<String>(),
        credentialSubject: json['credentialSubject'] as Map<String, dynamic>,
        credentialStatus: json['credentialStatus'] != null
            ? CredentialStatus.fromJson(
                json['credentialStatus'] as Map<String, dynamic>)
            : null,
      );
}

/// Verifiable Credential claims (token payload).
class VCClaims {
  final String issuer;
  final String subject;
  final String? jti;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final VerifiableCredential vc;

  VCClaims({
    required this.issuer,
    required this.subject,
    this.jti,
    required this.issuedAt,
    required this.expiresAt,
    required this.vc,
  });

  Map<String, dynamic> toJson() => {
        'iss': issuer,
        'sub': subject,
        if (jti != null) 'jti': jti,
        'iat': issuedAt.toIso8601String(),
        'exp': expiresAt.toIso8601String(),
        'vc': vc.toJson(),
      };

  factory VCClaims.fromJson(Map<String, dynamic> json) => VCClaims(
        issuer: json['iss'] as String,
        subject: json['sub'] as String,
        jti: json['jti'] as String?,
        issuedAt: DateTime.parse(json['iat'] as String),
        expiresAt: DateTime.parse(json['exp'] as String),
        vc: VerifiableCredential.fromJson(json['vc'] as Map<String, dynamic>),
      );

  /// Returns the credential ID for revocation checks.
  String? get credentialId => jti ?? vc.id;
}
