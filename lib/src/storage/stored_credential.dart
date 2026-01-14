import 'package:flutter/material.dart';

/// Status of a stored credential in the wallet.
enum StoredCredentialStatus {
  valid,
  pending,
  expired,
  revoked,
}

/// Type category for stored credentials.
enum StoredCredentialType {
  identity,
  education,
  employment,
  membership,
  financial,
  health,
  government,
  custom,
}

/// Represents a stored verifiable credential in the wallet.
class StoredCredential {
  final String id;
  final String name;
  final String issuer;
  final String issuerDid;
  final String? issuerPublicKey;
  final StoredCredentialType type;
  final StoredCredentialStatus status;
  final String token;
  final DateTime issuedAt;
  final DateTime? expiresAt;
  final DateTime storedAt;
  final String? description;
  final Map<String, dynamic>? claims;
  final Map<String, dynamic>? credentialSubject;
  final String? proof;

  StoredCredential({
    required this.id,
    required this.name,
    required this.issuer,
    required this.issuerDid,
    this.issuerPublicKey,
    required this.type,
    this.status = StoredCredentialStatus.valid,
    required this.token,
    required this.issuedAt,
    this.expiresAt,
    required this.storedAt,
    this.description,
    this.claims,
    this.credentialSubject,
    this.proof,
  });

  /// Creates a StoredCredential with minimal required fields.
  /// Automatically determines type and status.
  factory StoredCredential.create({
    required String id,
    required String name,
    required String issuer,
    required String issuerDid,
    String? issuerPublicKey,
    required String typeString,
    required String token,
    required DateTime issuedAt,
    DateTime? expiresAt,
    String? description,
    Map<String, dynamic>? claims,
    Map<String, dynamic>? credentialSubject,
    String? proof,
  }) {
    final type = _parseType(typeString);
    final status = _computeStatus(expiresAt);

    return StoredCredential(
      id: id,
      name: name,
      issuer: issuer,
      issuerDid: issuerDid,
      issuerPublicKey: issuerPublicKey,
      type: type,
      status: status,
      token: token,
      issuedAt: issuedAt,
      expiresAt: expiresAt,
      storedAt: DateTime.now().toUtc(),
      description: description,
      claims: claims,
      credentialSubject: credentialSubject,
      proof: proof,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'issuer': issuer,
        'issuerDid': issuerDid,
        if (issuerPublicKey != null) 'issuerPublicKey': issuerPublicKey,
        'type': type.name,
        'status': status.name,
        'token': token,
        'issuedAt': issuedAt.toIso8601String(),
        if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
        'storedAt': storedAt.toIso8601String(),
        if (description != null) 'description': description,
        if (claims != null) 'claims': claims,
        if (credentialSubject != null) 'credentialSubject': credentialSubject,
        if (proof != null) 'proof': proof,
      };

  factory StoredCredential.fromJson(Map<String, dynamic> json) {
    // Handle legacy format (type as string)
    final typeValue = json['type'];
    final StoredCredentialType type;
    if (typeValue is String) {
      // Check if it's an enum name or a credential type string
      final enumMatch =
          StoredCredentialType.values.where((e) => e.name == typeValue);
      if (enumMatch.isNotEmpty) {
        type = enumMatch.first;
      } else {
        type = _parseType(typeValue);
      }
    } else {
      type = StoredCredentialType.custom;
    }

    // Handle legacy format (no status field)
    final statusValue = json['status'] as String?;
    final StoredCredentialStatus status;
    if (statusValue != null) {
      status = _parseStatus(statusValue);
    } else {
      // Compute status from expiry date
      final expiresAt = json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'] as String)
          : null;
      status = _computeStatus(expiresAt);
    }

    return StoredCredential(
      id: json['id'] as String,
      name: json['name'] as String? ?? _defaultName(type),
      issuer: json['issuer'] as String? ?? json['issuerDid'] as String,
      issuerDid: json['issuerDid'] as String,
      issuerPublicKey: json['issuerPublicKey'] as String?,
      type: type,
      status: status,
      token: json['token'] as String,
      issuedAt: DateTime.parse(json['issuedAt'] as String),
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'] as String)
          : null,
      storedAt: DateTime.parse(json['storedAt'] as String),
      description: json['description'] as String?,
      claims: json['claims'] as Map<String, dynamic>?,
      credentialSubject: json['credentialSubject'] as Map<String, dynamic>?,
      proof: json['proof'] as String?,
    );
  }

  // Type parsing
  static StoredCredentialType _parseType(dynamic typeValue) {
    if (typeValue is List && typeValue.isNotEmpty) {
      typeValue = typeValue.first;
    }
    final typeStr = typeValue?.toString().toLowerCase() ?? '';

    if (typeStr.contains('identity') || typeStr.contains('id')) {
      return StoredCredentialType.identity;
    } else if (typeStr.contains('education') ||
        typeStr.contains('degree') ||
        typeStr.contains('diploma')) {
      return StoredCredentialType.education;
    } else if (typeStr.contains('employment') || typeStr.contains('work')) {
      return StoredCredentialType.employment;
    } else if (typeStr.contains('membership') || typeStr.contains('member')) {
      return StoredCredentialType.membership;
    } else if (typeStr.contains('financial') || typeStr.contains('bank')) {
      return StoredCredentialType.financial;
    } else if (typeStr.contains('health') || typeStr.contains('medical')) {
      return StoredCredentialType.health;
    } else if (typeStr.contains('government') || typeStr.contains('official')) {
      return StoredCredentialType.government;
    }
    return StoredCredentialType.custom;
  }

  static StoredCredentialStatus _parseStatus(String? statusStr) {
    switch (statusStr?.toLowerCase()) {
      case 'valid':
      case 'active':
        return StoredCredentialStatus.valid;
      case 'pending':
        return StoredCredentialStatus.pending;
      case 'expired':
        return StoredCredentialStatus.expired;
      case 'revoked':
        return StoredCredentialStatus.revoked;
      default:
        return StoredCredentialStatus.valid;
    }
  }

  static StoredCredentialStatus _computeStatus(DateTime? expiresAt) {
    if (expiresAt == null) return StoredCredentialStatus.valid;
    if (expiresAt.isBefore(DateTime.now().toUtc())) {
      return StoredCredentialStatus.expired;
    }
    return StoredCredentialStatus.valid;
  }

  static String _defaultName(StoredCredentialType type) {
    switch (type) {
      case StoredCredentialType.identity:
        return 'Identity Credential';
      case StoredCredentialType.education:
        return 'Education Credential';
      case StoredCredentialType.employment:
        return 'Employment Credential';
      case StoredCredentialType.membership:
        return 'Membership Credential';
      case StoredCredentialType.financial:
        return 'Financial Credential';
      case StoredCredentialType.health:
        return 'Health Credential';
      case StoredCredentialType.government:
        return 'Government Credential';
      case StoredCredentialType.custom:
        return 'Credential';
    }
  }

  // Display helpers

  /// Human-readable type label.
  String get typeLabel {
    switch (type) {
      case StoredCredentialType.identity:
        return 'Identity';
      case StoredCredentialType.education:
        return 'Education';
      case StoredCredentialType.employment:
        return 'Employment';
      case StoredCredentialType.membership:
        return 'Membership';
      case StoredCredentialType.financial:
        return 'Financial';
      case StoredCredentialType.health:
        return 'Health';
      case StoredCredentialType.government:
        return 'Government';
      case StoredCredentialType.custom:
        return 'Custom';
    }
  }

  /// Icon for this credential type.
  IconData get typeIcon {
    switch (type) {
      case StoredCredentialType.identity:
        return Icons.person_outline;
      case StoredCredentialType.education:
        return Icons.school_outlined;
      case StoredCredentialType.employment:
        return Icons.work_outline;
      case StoredCredentialType.membership:
        return Icons.card_membership_outlined;
      case StoredCredentialType.financial:
        return Icons.account_balance_outlined;
      case StoredCredentialType.health:
        return Icons.health_and_safety_outlined;
      case StoredCredentialType.government:
        return Icons.account_balance_outlined;
      case StoredCredentialType.custom:
        return Icons.description_outlined;
    }
  }

  /// Color associated with credential type.
  Color get typeColor {
    switch (type) {
      case StoredCredentialType.identity:
        return const Color(0xFF2196F3); // Blue
      case StoredCredentialType.education:
        return const Color(0xFF9C27B0); // Purple
      case StoredCredentialType.employment:
        return const Color(0xFF4CAF50); // Green
      case StoredCredentialType.membership:
        return const Color(0xFFFF9800); // Orange
      case StoredCredentialType.financial:
        return const Color(0xFF009688); // Teal
      case StoredCredentialType.health:
        return const Color(0xFFE91E63); // Pink
      case StoredCredentialType.government:
        return const Color(0xFF607D8B); // Blue Grey
      case StoredCredentialType.custom:
        return const Color(0xFF795548); // Brown
    }
  }

  /// Color for the current status.
  Color get statusColor {
    switch (status) {
      case StoredCredentialStatus.valid:
        return const Color(0xFF06C270); // Green
      case StoredCredentialStatus.pending:
        return const Color(0xFFEBBC2E); // Yellow
      case StoredCredentialStatus.expired:
        return const Color(0xFFFC9D3D); // Orange
      case StoredCredentialStatus.revoked:
        return const Color(0xFFCF000F); // Red
    }
  }

  /// Human-readable status label.
  String get statusLabel {
    switch (status) {
      case StoredCredentialStatus.valid:
        return 'Valid';
      case StoredCredentialStatus.pending:
        return 'Pending';
      case StoredCredentialStatus.expired:
        return 'Expired';
      case StoredCredentialStatus.revoked:
        return 'Revoked';
    }
  }

  /// Whether the credential is expiring within 30 days.
  bool get isExpiringSoon {
    if (expiresAt == null) return false;
    final daysUntilExpiry = expiresAt!.difference(DateTime.now()).inDays;
    return daysUntilExpiry > 0 && daysUntilExpiry <= 30;
  }

  /// Whether the credential is currently valid (not expired or revoked).
  bool get isValid =>
      status == StoredCredentialStatus.valid ||
      status == StoredCredentialStatus.pending;

  /// Days until expiration (null if no expiry, negative if expired).
  int? get daysUntilExpiry {
    if (expiresAt == null) return null;
    return expiresAt!.difference(DateTime.now()).inDays;
  }

  /// Issuer display name (shortens DID if no issuer name).
  String get issuerName {
    if (issuer != issuerDid) return issuer;
    // Shorten DID for display
    if (issuerDid.length > 20) {
      return '${issuerDid.substring(0, 12)}...${issuerDid.substring(issuerDid.length - 6)}';
    }
    return issuerDid;
  }

  /// Creates a copy with updated fields.
  StoredCredential copyWith({
    String? id,
    String? name,
    String? issuer,
    String? issuerDid,
    String? issuerPublicKey,
    StoredCredentialType? type,
    StoredCredentialStatus? status,
    String? token,
    DateTime? issuedAt,
    DateTime? expiresAt,
    DateTime? storedAt,
    String? description,
    Map<String, dynamic>? claims,
    Map<String, dynamic>? credentialSubject,
    String? proof,
  }) {
    return StoredCredential(
      id: id ?? this.id,
      name: name ?? this.name,
      issuer: issuer ?? this.issuer,
      issuerDid: issuerDid ?? this.issuerDid,
      issuerPublicKey: issuerPublicKey ?? this.issuerPublicKey,
      type: type ?? this.type,
      status: status ?? this.status,
      token: token ?? this.token,
      issuedAt: issuedAt ?? this.issuedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      storedAt: storedAt ?? this.storedAt,
      description: description ?? this.description,
      claims: claims ?? this.claims,
      credentialSubject: credentialSubject ?? this.credentialSubject,
      proof: proof ?? this.proof,
    );
  }

  /// Marks credential as revoked.
  StoredCredential revoke() =>
      copyWith(status: StoredCredentialStatus.revoked);

  /// Refreshes status based on current time.
  StoredCredential refreshStatus() {
    if (status == StoredCredentialStatus.revoked) return this;
    return copyWith(status: _computeStatus(expiresAt));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StoredCredential &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'StoredCredential(id: $id, name: $name, type: $typeLabel, status: $statusLabel)';
}
