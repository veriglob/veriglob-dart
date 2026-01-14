import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../crypto/encryption.dart';
import '../crypto/key_derivation.dart';
import '../utils/base58.dart';
import 'stored_credential.dart';

/// Ed25519 multicodec prefix (0xed01).
const _ed25519Multicodec = [0xed, 0x01];

/// Creates a DID from a public key (internal helper).
String _createDIDFromPublicKey(Uint8List publicKey) {
  final prefixedKey = Uint8List(_ed25519Multicodec.length + publicKey.length);
  prefixedKey.setRange(0, _ed25519Multicodec.length, _ed25519Multicodec);
  prefixedKey.setRange(_ed25519Multicodec.length, prefixedKey.length, publicKey);
  final encoded = 'z${Base58.encode(prefixedKey)}';
  return 'did:key:$encoded';
}

/// Wallet errors.
class WalletException implements Exception {
  final String message;
  WalletException(this.message);

  @override
  String toString() => 'WalletException: $message';
}

/// Wallet key pair storage.
class KeyPair {
  final Uint8List publicKey;
  final Uint8List privateKey;

  KeyPair({required this.publicKey, required this.privateKey});

  Map<String, dynamic> toJson() => {
        'publicKey': base64Encode(publicKey),
        'privateKey': base64Encode(privateKey),
      };

  factory KeyPair.fromJson(Map<String, dynamic> json) => KeyPair(
        publicKey: base64Decode(json['publicKey'] as String),
        privateKey: base64Decode(json['privateKey'] as String),
      );
}

/// Wallet data structure.
class WalletData {
  final int version;
  final DateTime createdAt;
  DateTime updatedAt;
  String? did;
  KeyPair? keys;
  final Map<String, StoredCredential> credentials;

  WalletData({
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    this.did,
    this.keys,
    Map<String, StoredCredential>? credentials,
  }) : credentials = credentials ?? {};

  Map<String, dynamic> toJson() => {
        'version': version,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        if (did != null) 'did': did,
        if (keys != null) 'keys': keys!.toJson(),
        'credentials':
            credentials.map((k, v) => MapEntry(k, v.toJson())),
      };

  factory WalletData.fromJson(Map<String, dynamic> json) => WalletData(
        version: json['version'] as int,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        did: json['did'] as String?,
        keys: json['keys'] != null
            ? KeyPair.fromJson(json['keys'] as Map<String, dynamic>)
            : null,
        credentials: (json['credentials'] as Map<String, dynamic>?)?.map(
              (k, v) =>
                  MapEntry(k, StoredCredential.fromJson(v as Map<String, dynamic>)),
            ) ??
            {},
      );
}

/// Encrypted wallet file format.
class _EncryptedWallet {
  final Uint8List salt;
  final Uint8List nonce;
  final Uint8List ciphertext;

  _EncryptedWallet({
    required this.salt,
    required this.nonce,
    required this.ciphertext,
  });

  Map<String, dynamic> toJson() => {
        'salt': base64Encode(salt),
        'nonce': base64Encode(nonce),
        'ciphertext': base64Encode(ciphertext),
      };

  factory _EncryptedWallet.fromJson(Map<String, dynamic> json) =>
      _EncryptedWallet(
        salt: base64Decode(json['salt'] as String),
        nonce: base64Decode(json['nonce'] as String),
        ciphertext: base64Decode(json['ciphertext'] as String),
      );
}

/// Wallet for storing keys and credentials.
class Wallet {
  final String path;
  final String _mnemonic;
  final WalletData _data;

  Wallet._({
    required this.path,
    required String mnemonic,
    required WalletData data,
  })  : _mnemonic = mnemonic,
        _data = data;

  /// Returns the wallet's mnemonic phrase.
  String get mnemonic => _mnemonic;

  /// Returns the wallet's DID.
  String? get did => _data.did;

  /// Creates a new wallet with the given mnemonic phrase.
  static Future<Wallet> create(String path, String mnemonic) async {
    if (await File(path).exists()) {
      throw WalletException('Wallet already exists at path');
    }

    final validationError = validateMnemonic(mnemonic);
    if (validationError != null) {
      throw WalletException(validationError);
    }

    // Create directory if needed
    final dir = Directory(File(path).parent.path);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final now = DateTime.now().toUtc();
    final wallet = Wallet._(
      path: path,
      mnemonic: mnemonic,
      data: WalletData(
        version: 1,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await wallet.save();
    return wallet;
  }

  /// Opens an existing wallet using the mnemonic phrase.
  static Future<Wallet> open(String path, String mnemonic) async {
    if (!await File(path).exists()) {
      throw WalletException('Wallet not found');
    }

    final validationError = validateMnemonic(mnemonic);
    if (validationError != null) {
      throw WalletException(validationError);
    }

    final fileData = await File(path).readAsString();
    final encryptedWallet =
        _EncryptedWallet.fromJson(jsonDecode(fileData) as Map<String, dynamic>);

    // Derive key from mnemonic
    final key = pbkdf2Derive(mnemonic, encryptedWallet.salt);

    // Decrypt
    final Uint8List plaintext;
    try {
      plaintext = decryptAesGcm(
        encryptedWallet.ciphertext,
        key,
        encryptedWallet.nonce,
      );
    } catch (_) {
      throw WalletException('Invalid mnemonic');
    }

    final walletData =
        WalletData.fromJson(jsonDecode(utf8.decode(plaintext)) as Map<String, dynamic>);

    return Wallet._(
      path: path,
      mnemonic: mnemonic,
      data: walletData,
    );
  }

  /// Checks if a wallet exists at the given path.
  static Future<bool> exists(String path) async {
    return File(path).exists();
  }

  /// Recovers a wallet using a mnemonic phrase.
  ///
  /// This creates a new wallet file at [path] and derives the DID/keys
  /// from the provided mnemonic. Use this when recovering on a new device
  /// or after the wallet file was lost.
  ///
  /// Note: This only recovers the DID and keys. Credentials cannot be
  /// recovered from the mnemonic alone - use [recoverFromBackup] if you
  /// have a wallet backup.
  static Future<Wallet> recover(String path, String mnemonic) async {
    if (await File(path).exists()) {
      throw WalletException('Wallet already exists at path. Use open() instead.');
    }

    final validationError = validateMnemonic(mnemonic);
    if (validationError != null) {
      throw WalletException(validationError);
    }

    // Create directory if needed
    final dir = Directory(File(path).parent.path);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    // Derive keys from mnemonic - these will be deterministic
    final derivedKeys = deriveKeysFromMnemonic(mnemonic);

    // Create DID from public key
    // Import the DID creation function
    final did = _createDIDFromPublicKey(derivedKeys.publicKey);

    final now = DateTime.now().toUtc();
    final wallet = Wallet._(
      path: path,
      mnemonic: mnemonic,
      data: WalletData(
        version: 1,
        createdAt: now,
        updatedAt: now,
        did: did,
        keys: KeyPair(
          publicKey: derivedKeys.publicKey,
          privateKey: derivedKeys.privateKey,
        ),
      ),
    );

    await wallet.save();
    return wallet;
  }

  /// Recovers a wallet from a JSON backup.
  ///
  /// Use this when you have a wallet backup created via [export].
  /// This restores all data including credentials.
  static Future<Wallet> recoverFromBackup(
    String path,
    String mnemonic,
    String backupJson,
  ) async {
    if (await File(path).exists()) {
      throw WalletException('Wallet already exists at path');
    }

    final validationError = validateMnemonic(mnemonic);
    if (validationError != null) {
      throw WalletException(validationError);
    }

    // Create directory if needed
    final dir = Directory(File(path).parent.path);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    // Parse backup data
    final WalletData walletData;
    try {
      walletData = WalletData.fromJson(
        jsonDecode(backupJson) as Map<String, dynamic>,
      );
    } catch (e) {
      throw WalletException('Invalid backup data: $e');
    }

    // Update timestamps
    walletData.updatedAt = DateTime.now().toUtc();

    final wallet = Wallet._(
      path: path,
      mnemonic: mnemonic,
      data: walletData,
    );

    await wallet.save();
    return wallet;
  }

  /// Attempts to open an existing wallet, or recovers it if not found.
  ///
  /// This is a convenience method that tries to open the wallet first,
  /// and if it doesn't exist, recovers it from the mnemonic.
  static Future<Wallet> openOrRecover(String path, String mnemonic) async {
    if (await File(path).exists()) {
      return open(path, mnemonic);
    }
    return recover(path, mnemonic);
  }

  /// Saves the wallet to disk.
  Future<void> save() async {
    _data.updatedAt = DateTime.now().toUtc();

    final plaintext = Uint8List.fromList(utf8.encode(jsonEncode(_data.toJson())));

    // Generate salt
    final salt = generateRandomBytes(32);

    // Derive key from mnemonic
    final key = pbkdf2Derive(_mnemonic, salt);

    // Generate nonce
    final nonce = generateRandomBytes(12);

    // Encrypt
    final ciphertext = encryptAesGcm(plaintext, key, nonce);

    final encryptedWallet = _EncryptedWallet(
      salt: salt,
      nonce: nonce,
      ciphertext: ciphertext,
    );

    await File(path).writeAsString(jsonEncode(encryptedWallet.toJson()));
  }

  /// Sets the key pair and DID in the wallet.
  Future<void> setKeys(Uint8List publicKey, Uint8List privateKey, String did) async {
    _data.did = did;
    _data.keys = KeyPair(publicKey: publicKey, privateKey: privateKey);
    await save();
  }

  /// Gets the key pair from the wallet.
  KeyPair? getKeys() => _data.keys;

  /// Adds a credential to the wallet.
  Future<void> addCredential(StoredCredential credential) async {
    if (_data.credentials.containsKey(credential.id)) {
      throw WalletException('Credential already exists');
    }
    _data.credentials[credential.id] = credential;
    await save();
  }

  /// Gets a credential by ID.
  StoredCredential? getCredential(String id) => _data.credentials[id];

  /// Lists all credentials.
  List<StoredCredential> listCredentials() => _data.credentials.values.toList();

  /// Removes a credential by ID.
  Future<void> removeCredential(String id) async {
    if (!_data.credentials.containsKey(id)) {
      throw WalletException('Credential not found');
    }
    _data.credentials.remove(id);
    await save();
  }

  /// Exports wallet data as JSON (for backup).
  String export() => jsonEncode(_data.toJson());
}
