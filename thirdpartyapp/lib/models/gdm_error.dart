/// GDM Error Model
/// Maps GDM API v1.5 error codes to user-friendly messages
class GDMError {
  final int code;
  final String message;
  final String? statusWord;
  final String? additionalInfo;

  GDMError({
    required this.code,
    required this.message,
    this.statusWord,
    this.additionalInfo,
  });

  /// Parse error from URL parameters
  factory GDMError.fromUri(Uri uri) {
    final errorCode = int.tryParse(uri.queryParameters['errorCode'] ?? '0') ?? 0;
    final errorMsg = uri.queryParameters['errorMsg'] ?? 'Unknown error';
    final statusWord = uri.queryParameters['statusWord'];

    return GDMError(
      code: errorCode,
      message: errorMsg,
      statusWord: statusWord,
    );
  }

  /// Get user-friendly message based on error code
  String get userFriendlyMessage {
    switch (code) {
      // Success
      case 0:
        return 'Success';

      // Device Registration/Activation (-1 to -4)
      case -1:
        return 'Token is not registered. Please contact your administrator.';
      case -2:
        return 'Token is not active. Please contact your administrator.';
      case -3:
        return 'Token is not allocated. Please contact your administrator.';
      case -4:
        return 'Cannot connect to device manager. Please check your connection.';

      // PKCS#11 Errors (-100 to -123)
      case -100:
        return 'Failed to initialize token. Please try reconnecting.';
      case -101:
        return 'Cannot read token information. Please try again.';
      case -103:
        return 'Failed to read certificates. Please try again.';
      case -104:
        return 'Failed to read certificate data. Please try again.';
      case -105:
        return 'Incorrect PIN. Please try again.';
      case -107:
        return 'Failed to generate key pair. Please try again.';
      case -108:
        return 'Failed to load certificate. Please check the certificate file.';
      case -118:
        return 'Certificate not found on token.';
      case -119:
        return 'Certificate has expired. Please renew your certificate.';
      case -122:
        return 'Invalid command. Please try again.';
      case -123:
        return 'An error occurred. Please try again.';

      // Authentication Errors (-124 to -153)
      case -124:
        return 'Invalid application ID. Please restart the app.';
      case -148:
        return 'Invalid secret code. Please try again.';
      case -149:
        return 'Authentication failed. Please try again.';
      case -153:
        return 'Authentication not completed. Please try again.';

      // Operation Errors (-154 to -186)
      case -154:
        return 'Invalid token serial number.';
      case -159:
        return 'No token connected. Please insert your token.';
      case -160:
        return 'No card reader found. Please check your connection.';
      case -163:
        return 'Token not connected. Please insert your token.';
      case -164:
        return 'No certificates found on token. Please import certificates.';
      case -165:
        return 'Certificate import failed. Please check the file and password.';
      case -179:
        return 'Invalid PIN format. Please enter a valid PIN.';

      // APDU Errors (-127 to -147)
      case -130:
        return 'Card reader not found. Please check your USB connection.';
      case -131:
        return 'Failed to communicate with token. Please try again.';

      // Custom APDU Operations (-1001 to -1015)
      case -1001:
        return 'Failed to access token. Please try again.';
      case -1002:
        return 'Failed to access token. Please try again.';
      case -1003:
        return 'Certificate file not found on token.';
      case -1006:
        return 'PIN verification failed. Please check your PIN.';
      case -1007:
        return 'Signing failed. Please try again.';
      case -1008:
        return 'Encryption failed. Please try again.';
      case -1009:
        return 'Decryption failed. Please try again.';
      case -1010:
        return 'Failed to read serial number. Please try again.';
      case -1011:
        return 'No response from token. Please check your connection.';
      case -1012:
        return 'Invalid response from token. Please try again.';
      case -1013:
        return 'Operation timeout. Please try again.';
      case -1014:
        return 'Token not present. Please insert your token.';
      case -1015:
        return 'Failed to connect to token. Please try again.';

      // Default
      default:
        return message;
    }
  }

  /// Get icon for error severity
  String get severityIcon {
    if (code == 0) return '✅';
    if (code >= -4) return '⚠️';
    if (code >= -123) return '❌';
    if (code >= -186) return '🔒';
    return '❌';
  }

  /// Check if error is recoverable
  bool get isRecoverable {
    switch (code) {
      case -105: // Wrong PIN
      case -1006: // PIN verification failed
      case -131: // Transmission failed
      case -1011: // No response
      case -1013: // Timeout
        return true;
      default:
        return false;
    }
  }

  /// Get suggested action for user
  String? get suggestedAction {
    switch (code) {
      case -105:
      case -1006:
        return 'Please check your PIN and try again. Make sure Caps Lock is off.';
      case -159:
      case -163:
      case -1014:
        return 'Please insert your token and try again.';
      case -130:
        return 'Please check your USB connection and try again.';
      case -164:
        return 'Please import certificates to your token first.';
      case -119:
        return 'Please contact your certificate authority to renew.';
      case -1011:
      case -1013:
        return 'Please check your token connection and try again.';
      default:
        return null;
    }
  }

  @override
  String toString() {
    return 'GDMError(code: $code, message: $message, statusWord: $statusWord)';
  }
}
