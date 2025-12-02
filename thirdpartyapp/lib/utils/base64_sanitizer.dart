/// Utility to sanitize Base64 strings
/// Removes spaces, newlines, and fixes common transcription errors
class Base64Sanitizer {
  /// Sanitize a Base64 string
  /// - Removes PEM headers if present
  /// - Removes all whitespace (spaces, newlines, tabs)
  /// - Keeps only valid Base64 characters (A-Z, a-z, 0-9, +, /, =)
  /// NOTE: Does NOT replace look-alike characters - Base64 from iOS is already correct!
  static String sanitize(String input) {
    if (input.isEmpty) return input;
    
    var cleaned = input;
    
    // Step 0: Remove PEM headers if present (MUST be done first!)
    cleaned = cleaned.replaceAll(RegExp(r'-----BEGIN [A-Z ]+-----'), '');
    cleaned = cleaned.replaceAll(RegExp(r'-----END [A-Z ]+-----'), '');
    
    // Step 1: Remove all whitespace
    cleaned = cleaned.replaceAll(' ', '');
    cleaned = cleaned.replaceAll('\n', '');
    cleaned = cleaned.replaceAll('\r', '');
    cleaned = cleaned.replaceAll('\t', '');
    
    // Step 2: Keep only valid Base64 characters
    // Valid: A-Z, a-z, 0-9, +, /, =
    // Do NOT replace characters - just filter invalid ones
    final validChars = RegExp(r'[A-Za-z0-9+/=]');
    cleaned = cleaned.split('').where((char) => validChars.hasMatch(char)).join();
    
    return cleaned;
  }
  
  /// Check if a string is valid Base64 (after sanitization)
  static bool isValidBase64(String input) {
    if (input.isEmpty) return false;
    
    final sanitized = sanitize(input);
    
    // Base64 length must be multiple of 4
    if (sanitized.length % 4 != 0) return false;
    
    // Check if it contains only valid Base64 characters
    final validPattern = RegExp(r'^[A-Za-z0-9+/]*={0,2}$');
    return validPattern.hasMatch(sanitized);
  }
  
  /// Add PEM headers to Base64 certificate data
  static String toPEM(String base64, {String type = 'CERTIFICATE'}) {
    final sanitized = sanitize(base64);
    
    // Split into 64-character lines (standard PEM format)
    final lines = <String>[];
    for (var i = 0; i < sanitized.length; i += 64) {
      final end = (i + 64 < sanitized.length) ? i + 64 : sanitized.length;
      lines.add(sanitized.substring(i, end));
    }
    
    return '-----BEGIN $type-----\n${lines.join('\n')}\n-----END $type-----';
  }
  
  /// Remove PEM headers from certificate data
  static String fromPEM(String pem) {
    var cleaned = pem;
    
    // Remove BEGIN/END headers
    cleaned = cleaned.replaceAll(RegExp(r'-----BEGIN [A-Z ]+-----'), '');
    cleaned = cleaned.replaceAll(RegExp(r'-----END [A-Z ]+-----'), '');
    
    // Sanitize the remaining Base64
    return sanitize(cleaned);
  }
  
  /// Get statistics about the Base64 string
  static Map<String, dynamic> getStats(String input) {
    final original = input;
    final sanitized = sanitize(input);
    
    return {
      'originalLength': original.length,
      'sanitizedLength': sanitized.length,
      'removedChars': original.length - sanitized.length,
      'hasWhitespace': original.contains(RegExp(r'\s')),
      'hasInvalidChars': original.length != sanitized.length,
      'isValid': isValidBase64(original),
      'isPEM': original.contains('-----BEGIN'),
    };
  }
}
