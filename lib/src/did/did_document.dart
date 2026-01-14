/// W3C DID Document model.
class DIDDocument {
  final List<String> context;
  final String id;
  final List<VerificationMethod> verificationMethod;
  final List<String> authentication;
  final List<String> assertionMethod;

  DIDDocument({
    required this.context,
    required this.id,
    required this.verificationMethod,
    required this.authentication,
    required this.assertionMethod,
  });

  Map<String, dynamic> toJson() => {
    '@context': context,
    'id': id,
    'verificationMethod': verificationMethod.map((v) => v.toJson()).toList(),
    'authentication': authentication,
    'assertionMethod': assertionMethod,
  };

  factory DIDDocument.fromJson(Map<String, dynamic> json) => DIDDocument(
    context: (json['@context'] as List).cast<String>(),
    id: json['id'] as String,
    verificationMethod: (json['verificationMethod'] as List)
        .map((v) => VerificationMethod.fromJson(v as Map<String, dynamic>))
        .toList(),
    authentication: (json['authentication'] as List).cast<String>(),
    assertionMethod: (json['assertionMethod'] as List).cast<String>(),
  );
}

/// Verification method within a DID Document.
class VerificationMethod {
  final String id;
  final String type;
  final String controller;
  final String publicKeyBase58;

  VerificationMethod({
    required this.id,
    required this.type,
    required this.controller,
    required this.publicKeyBase58,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'controller': controller,
    'publicKeyBase58': publicKeyBase58,
  };

  factory VerificationMethod.fromJson(Map<String, dynamic> json) =>
      VerificationMethod(
        id: json['id'] as String,
        type: json['type'] as String,
        controller: json['controller'] as String,
        publicKeyBase58: json['publicKeyBase58'] as String,
      );
}
