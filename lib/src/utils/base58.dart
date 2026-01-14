import 'dart:typed_data';

/// Base58 encoding/decoding using the Bitcoin alphabet.
/// Used for multibase encoding in DIDs.
class Base58 {
  static const String _alphabet =
      '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';

  static final Map<String, int> _alphabetMap = {
    for (var i = 0; i < _alphabet.length; i++) _alphabet[i]: i
  };

  /// Encodes bytes to a Base58 string.
  static String encode(Uint8List input) {
    if (input.isEmpty) return '';

    // Count leading zeros
    var zeros = 0;
    for (var i = 0; i < input.length && input[i] == 0; i++) {
      zeros++;
    }

    // Allocate enough space in big-endian base58 representation
    final size = ((input.length - zeros) * 138 ~/ 100) + 1;
    final b58 = List<int>.filled(size, 0);

    // Process the bytes
    for (var i = zeros; i < input.length; i++) {
      var carry = input[i];
      var j = size - 1;

      while (carry != 0 || j >= size - (i - zeros + 1) * 138 ~/ 100 - 1) {
        carry += 256 * b58[j];
        b58[j] = carry % 58;
        carry ~/= 58;
        j--;
        if (j < 0) break;
      }
    }

    // Skip leading zeros in base58 result
    var it = 0;
    while (it < size && b58[it] == 0) {
      it++;
    }

    // Translate the result into a string
    final result = StringBuffer();

    // Add leading '1's for each leading zero byte
    for (var i = 0; i < zeros; i++) {
      result.write('1');
    }

    // Add the rest
    while (it < size) {
      result.write(_alphabet[b58[it]]);
      it++;
    }

    return result.toString();
  }

  /// Decodes a Base58 string to bytes.
  static Uint8List decode(String input) {
    if (input.isEmpty) return Uint8List(0);

    // Count leading '1's (zeros)
    var zeros = 0;
    for (var i = 0; i < input.length && input[i] == '1'; i++) {
      zeros++;
    }

    // Allocate enough space in big-endian base256 representation
    final size = ((input.length - zeros) * 733 ~/ 1000) + 1;
    final b256 = List<int>.filled(size, 0);

    // Process the characters
    for (var i = zeros; i < input.length; i++) {
      final ch = input[i];
      final charValue = _alphabetMap[ch];

      if (charValue == null) {
        throw FormatException('Invalid Base58 character: $ch');
      }

      var carry = charValue;
      var j = size - 1;
      while (carry != 0 || j >= size - (i - zeros + 1) * 733 ~/ 1000 - 1) {
        carry = carry + 58 * b256[j];
        b256[j] = carry % 256;
        carry ~/= 256;
        j--;
        if (j < 0) break;
      }
    }

    // Skip leading zeros in base256 result
    var it = 0;
    while (it < size && b256[it] == 0) {
      it++;
    }

    // Build result with leading zeros
    final result = Uint8List(zeros + (size - it));
    var idx = zeros;
    while (it < size) {
      result[idx++] = b256[it++];
    }

    return result;
  }
}
