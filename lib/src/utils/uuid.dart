import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Generates a UUID v4 string.
String generateUuid() => _uuid.v4();

/// Generates a URN-formatted UUID (urn:uuid:...).
String generateUrnUuid() => 'urn:uuid:${_uuid.v4()}';
