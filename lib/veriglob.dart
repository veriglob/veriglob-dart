/// Veriglob decentralized identity protocol - Dart implementation.
///
/// This library provides core functionality for:
/// - DID (Decentralized Identifier) creation and resolution
/// - Verifiable Credential issuance and verification
/// - Verifiable Presentation creation and verification
/// - Encrypted wallet storage
/// - Credential revocation management
library;

// Crypto
export 'src/crypto/ed25519.dart'
    show
        Ed25519KeyPair,
        generateEd25519KeyPair,
        generateEd25519KeyPairFromSeed,
        signEd25519,
        verifyEd25519;
export 'src/crypto/key_derivation.dart'
    show deriveKeysFromMnemonic, validateMnemonic, pbkdf2Derive, generateSalt;
export 'src/crypto/encryption.dart'
    show encryptAesGcm, decryptAesGcm, EncryptedData, generateRandomBytes;

// DID
export 'src/did/did_document.dart' show DIDDocument, VerificationMethod;
export 'src/did/did_key.dart' show DIDKey, createDIDKey;
export 'src/did/resolver.dart'
    show Resolver, resolveDID, DIDResolutionException;

// Verifiable Credentials
export 'src/vc/subjects.dart'
    show
        CredentialSubject,
        IdentitySubject,
        EducationSubject,
        EmploymentSubject,
        MembershipSubject,
        credentialTypeIdentity,
        credentialTypeEducation,
        credentialTypeEmployment,
        credentialTypeMembership;
export 'src/vc/claims.dart'
    show VCClaims, VerifiableCredential, CredentialStatus;
export 'src/vc/credential.dart' show issueVC, verifyVC, VerificationException;

// Presentations
export 'src/presentation/presentation.dart'
    show
        VerifiablePresentation,
        VPClaims,
        createPresentation,
        verifyPresentation,
        generateNonce,
        PresentationVerificationException;

// Storage
export 'src/storage/stored_credential.dart'
    show StoredCredential, StoredCredentialStatus, StoredCredentialType;
export 'src/storage/wallet.dart'
    show Wallet, WalletData, KeyPair, WalletException;

// Revocation
export 'src/revocation/registry.dart'
    show
        RevocationRegistry,
        RevocationEntry,
        RevocationStatus,
        RevocationException,
        generateCredentialId;

// Utils
export 'src/utils/base58.dart' show Base58;
export 'src/utils/uuid.dart' show generateUuid, generateUrnUuid;

// Verification (Enterprise Feature)
export 'src/verification/verification_request.dart'
    show VerificationRequest, VerificationResponse, ClaimDemand, ClaimType;

// Flutter Widgets (Enterprise Feature)
export 'src/widgets/widgets.dart';
