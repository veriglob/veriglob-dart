import 'dart:convert';
import 'dart:io';

import '../utils/uuid.dart';

/// Revocation status of a credential.
enum RevocationStatus { active, revoked }

/// Exception thrown for revocation registry errors.
class RevocationException implements Exception {
  final String message;
  RevocationException(this.message);

  @override
  String toString() => 'RevocationException: $message';
}

/// Entry in the revocation registry.
class RevocationEntry {
  final String credentialId;
  final String issuerDid;
  final String subjectDid;
  RevocationStatus status;
  final DateTime issuedAt;
  DateTime? revokedAt;
  String? reason;

  RevocationEntry({
    required this.credentialId,
    required this.issuerDid,
    required this.subjectDid,
    required this.status,
    required this.issuedAt,
    this.revokedAt,
    this.reason,
  });

  Map<String, dynamic> toJson() => {
        'credentialId': credentialId,
        'issuerDid': issuerDid,
        'subjectDid': subjectDid,
        'status': status.name,
        'issuedAt': issuedAt.toIso8601String(),
        if (revokedAt != null) 'revokedAt': revokedAt!.toIso8601String(),
        if (reason != null) 'reason': reason,
      };

  factory RevocationEntry.fromJson(Map<String, dynamic> json) =>
      RevocationEntry(
        credentialId: json['credentialId'] as String,
        issuerDid: json['issuerDid'] as String,
        subjectDid: json['subjectDid'] as String,
        status: RevocationStatus.values.byName(json['status'] as String),
        issuedAt: DateTime.parse(json['issuedAt'] as String),
        revokedAt: json['revokedAt'] != null
            ? DateTime.parse(json['revokedAt'] as String)
            : null,
        reason: json['reason'] as String?,
      );
}

/// Revocation registry for managing credential status.
class RevocationRegistry {
  final Map<String, RevocationEntry> _entries;
  final String? _path;

  RevocationRegistry._({
    Map<String, RevocationEntry>? entries,
    String? path,
  })  : _entries = entries ?? {},
        _path = path;

  /// Creates a new in-memory revocation registry.
  factory RevocationRegistry() => RevocationRegistry._();

  /// Creates a registry that persists to a file.
  static Future<RevocationRegistry> withFile(String path) async {
    final entries = <String, RevocationEntry>{};

    if (await File(path).exists()) {
      final data = await File(path).readAsString();
      if (data.isNotEmpty) {
        final json = jsonDecode(data) as Map<String, dynamic>;
        for (final entry in json.entries) {
          entries[entry.key] =
              RevocationEntry.fromJson(entry.value as Map<String, dynamic>);
        }
      }
    }

    return RevocationRegistry._(entries: entries, path: path);
  }

  /// Registers a new credential in the registry.
  Future<void> register(
    String credentialId,
    String issuerDid,
    String subjectDid,
  ) async {
    _entries[credentialId] = RevocationEntry(
      credentialId: credentialId,
      issuerDid: issuerDid,
      subjectDid: subjectDid,
      status: RevocationStatus.active,
      issuedAt: DateTime.now().toUtc(),
    );
    await _save();
  }

  /// Revokes a credential.
  Future<void> revoke(String credentialId, String reason) async {
    final entry = _entries[credentialId];
    if (entry == null) {
      throw RevocationException('Credential not found in registry');
    }
    if (entry.status == RevocationStatus.revoked) {
      throw RevocationException('Credential already revoked');
    }

    entry.status = RevocationStatus.revoked;
    entry.revokedAt = DateTime.now().toUtc();
    entry.reason = reason;
    await _save();
  }

  /// Checks the status of a credential.
  RevocationEntry? checkStatus(String credentialId) => _entries[credentialId];

  /// Returns whether a credential is revoked.
  bool isRevoked(String credentialId) {
    final entry = _entries[credentialId];
    if (entry == null) return false;
    return entry.status == RevocationStatus.revoked;
  }

  /// Lists all credentials issued by a specific DID.
  List<RevocationEntry> listByIssuer(String issuerDid) => _entries.values
      .where((e) => e.issuerDid == issuerDid)
      .toList();

  /// Lists all credentials for a specific subject DID.
  List<RevocationEntry> listBySubject(String subjectDid) => _entries.values
      .where((e) => e.subjectDid == subjectDid)
      .toList();

  /// Exports all entries as JSON.
  String export() => jsonEncode(
        _entries.map((k, v) => MapEntry(k, v.toJson())),
      );

  Future<void> _save() async {
    if (_path == null) return;

    final data = jsonEncode(_entries.map((k, v) => MapEntry(k, v.toJson())));
    await File(_path).writeAsString(data);
  }
}

/// Generates a unique credential ID.
String generateCredentialId() => generateUrnUuid();
