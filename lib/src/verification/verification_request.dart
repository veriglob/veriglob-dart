import 'dart:convert';

import '../utils/uuid.dart';

/// Types of claims that can be requested for verification.
enum ClaimType {
  givenName,
  familyName,
  dateOfBirth,
  nationality,
  documentType,
  documentId,
  address,
  degree,
  institution,
  graduationDate,
  employer,
  jobTitle,
  employmentStatus,
  membershipStatus,
  custom,
}

/// A single claim demand in a verification request.
class ClaimDemand {
  final String claimKey;
  final bool required;
  final bool useZkp;
  final String? zkpType;
  final Map<String, dynamic>? zkpParams;

  ClaimDemand({
    required this.claimKey,
    this.required = true,
    this.useZkp = false,
    this.zkpType,
    this.zkpParams,
  });

  Map<String, dynamic> toJson() => {
        'claimKey': claimKey,
        'required': required,
        'useZkp': useZkp,
        if (zkpType != null) 'zkpType': zkpType,
        if (zkpParams != null) 'zkpParams': zkpParams,
      };

  factory ClaimDemand.fromJson(Map<String, dynamic> json) => ClaimDemand(
        claimKey: json['claimKey'] as String,
        required: json['required'] as bool? ?? true,
        useZkp: json['useZkp'] as bool? ?? false,
        zkpType: json['zkpType'] as String?,
        zkpParams: json['zkpParams'] as Map<String, dynamic>?,
      );
}

/// A verification request that can be encoded as a QR code.
class VerificationRequest {
  final String requestId;
  final String verifierDid;
  final String verifierName;
  final List<ClaimDemand> claimDemands;
  final List<String>? acceptedCredentialTypes;
  final String challenge;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String? callbackUrl;
  final String? deepLinkScheme;

  VerificationRequest({
    String? requestId,
    required this.verifierDid,
    required this.verifierName,
    required this.claimDemands,
    this.acceptedCredentialTypes,
    String? challenge,
    DateTime? createdAt,
    DateTime? expiresAt,
    this.callbackUrl,
    this.deepLinkScheme,
  })  : requestId = requestId ?? generateUuid(),
        challenge = challenge ?? generateUuid(),
        createdAt = createdAt ?? DateTime.now().toUtc(),
        expiresAt = expiresAt ?? DateTime.now().toUtc().add(const Duration(minutes: 15));

  /// Converts the request to a JSON map.
  Map<String, dynamic> toJson() => {
        'requestId': requestId,
        'verifierDid': verifierDid,
        'verifierName': verifierName,
        'claimDemands': claimDemands.map((c) => c.toJson()).toList(),
        if (acceptedCredentialTypes != null)
          'acceptedCredentialTypes': acceptedCredentialTypes,
        'challenge': challenge,
        'createdAt': createdAt.toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
        if (callbackUrl != null) 'callbackUrl': callbackUrl,
        if (deepLinkScheme != null) 'deepLinkScheme': deepLinkScheme,
      };

  /// Creates a request from a JSON map.
  factory VerificationRequest.fromJson(Map<String, dynamic> json) =>
      VerificationRequest(
        requestId: json['requestId'] as String,
        verifierDid: json['verifierDid'] as String,
        verifierName: json['verifierName'] as String,
        claimDemands: (json['claimDemands'] as List)
            .map((c) => ClaimDemand.fromJson(c as Map<String, dynamic>))
            .toList(),
        acceptedCredentialTypes:
            (json['acceptedCredentialTypes'] as List?)?.cast<String>(),
        challenge: json['challenge'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        expiresAt: DateTime.parse(json['expiresAt'] as String),
        callbackUrl: json['callbackUrl'] as String?,
        deepLinkScheme: json['deepLinkScheme'] as String?,
      );

  /// Encodes the request as a base64 string for QR code.
  String toQrData() {
    final json = toJson();
    final jsonString = jsonEncode(json);
    return base64Url.encode(utf8.encode(jsonString));
  }

  /// Decodes a verification request from QR code data.
  static VerificationRequest fromQrData(String qrData) {
    final jsonString = utf8.decode(base64Url.decode(qrData));
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    return VerificationRequest.fromJson(json);
  }

  /// Creates a deep link URL for the verification request.
  String toDeepLink() {
    final scheme = deepLinkScheme ?? 'veriglob';
    return '$scheme://verify?data=${toQrData()}';
  }

  /// Checks if the request has expired.
  bool get isExpired => DateTime.now().toUtc().isAfter(expiresAt);
}

/// Response from a holder after scanning a verification request.
class VerificationResponse {
  final String requestId;
  final String holderDid;
  final String presentationToken;
  final DateTime submittedAt;

  VerificationResponse({
    required this.requestId,
    required this.holderDid,
    required this.presentationToken,
    DateTime? submittedAt,
  }) : submittedAt = submittedAt ?? DateTime.now().toUtc();

  Map<String, dynamic> toJson() => {
        'requestId': requestId,
        'holderDid': holderDid,
        'presentationToken': presentationToken,
        'submittedAt': submittedAt.toIso8601String(),
      };

  factory VerificationResponse.fromJson(Map<String, dynamic> json) =>
      VerificationResponse(
        requestId: json['requestId'] as String,
        holderDid: json['holderDid'] as String,
        presentationToken: json['presentationToken'] as String,
        submittedAt: DateTime.parse(json['submittedAt'] as String),
      );
}
