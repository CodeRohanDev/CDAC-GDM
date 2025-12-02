# Frontend Error Handling Implementation

**Date:** November 27, 2025  
**Status:** ✅ Complete  
**Part of:** Phase 1 - Foundation & Core Operations

---

## Overview

Implemented comprehensive error handling on the Flutter/Dart frontend to match the backend GDM error system. Users now see helpful, actionable error messages instead of cryptic error codes.

---

## Files Created

### 1. `thirdpartyapp/lib/models/gdm_error.dart`
**Purpose:** GDM Error Model

**Features:**
- Parses error codes from URI parameters
- Maps error codes to user-friendly messages
- Provides severity icons (✅ ⚠️ ❌ 🔒)
- Identifies recoverable errors
- Suggests actions for common errors

**Error Code Coverage:**
- Success (0)
- Device Registration/Activation (-1 to -4)
- PKCS#11 Errors (-100 to -123)
- Authentication Errors (-124 to -153)
- Operation Errors (-154 to -186)
- APDU Errors (-127 to -147)
- Custom APDU Operations (-1001 to -1015)

**Example Usage:**
```dart
// Parse from URI
final error = GDMError.fromUri(uri);

// Get user-friendly message
print(error.userFriendlyMessage);
// "Incorrect PIN. Please try again."

// Check if recoverable
if (error.isRecoverable) {
  // Show retry button
}

// Get suggested action
print(error.suggestedAction);
// "Please check your PIN and try again. Make sure Caps Lock is off."
```

---

### 2. `thirdpartyapp/lib/widgets/error_dialog.dart`
**Purpose:** Error Display Widgets

**Components:**

#### ErrorDialog
Full-screen dialog with:
- Error severity icon
- User-friendly message
- Suggested action (if available)
- Technical details (expandable)
- Retry button (for recoverable errors)
- Close button

**Example Usage:**
```dart
// Show error dialog
ErrorDialog.show(
  context,
  error,
  onRetry: () {
    // Retry the operation
  },
);

// Show from URI
ErrorDialog.showFromUri(
  context,
  uri,
  onRetry: retryFunction,
);
```

#### ErrorSnackbar
Brief notification at bottom with:
- Error severity icon
- User-friendly message
- Details button (opens ErrorDialog)
- Auto-dismiss after 4 seconds

**Example Usage:**
```dart
// Show error snackbar
ErrorSnackbar.show(context, error);
```

---

## Files Modified

### `thirdpartyapp/lib/screens/home_screen.dart`

**Changes:**
1. Added imports for GDMError and ErrorDialog
2. Updated handleResult() to show error snackbar on failure
3. Updated _handlePinVerificationResult() to show error dialog with retry
4. Updated _handleCertificateResult() to show error snackbar

**Before:**
```dart
ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(
    content: Text('❌ ${errorMsg ?? errorCode ?? "PIN verification failed"}'),
    backgroundColor: Colors.red,
  ),
);
```

**After:**
```dart
final error = GDMError.fromUri(uri);
ErrorDialog.show(
  context,
  error,
  onRetry: error.isRecoverable ? _verifyPinStandalone : null,
);
```

---

## Error Message Examples

### Before (Technical)
```
Error: -105
Message: Token login failed
```

### After (User-Friendly)
```
❌ Incorrect PIN. Please try again.

💡 Please check your PIN and try again. Make sure Caps Lock is off.

Technical Details:
  Error Code: -105
  Status Word: 69 82
  Message: Token login failed
```

---

## Error Code Mapping

### Common Errors

| Code | Technical Message | User-Friendly Message | Suggested Action |
|------|------------------|----------------------|------------------|
| -105 | Token login failed | Incorrect PIN. Please try again. | Please check your PIN and try again. Make sure Caps Lock is off. |
| -159 | No token connected | No token connected. Please insert your token. | Please insert your token and try again. |
| -164 | No certificates found | No certificates found on token. Please import certificates. | Please import certificates to your token first. |
| -119 | Certificate expired | Certificate has expired. Please renew your certificate. | Please contact your certificate authority to renew. |
| -130 | Reader not found | Card reader not found. Please check your USB connection. | Please check your USB connection and try again. |
| -1011 | No response | No response from token. Please check your connection. | Please check your token connection and try again. |

---

## User Experience Improvements

### 1. Clear Error Messages
- ❌ Before: "Error code -105"
- ✅ After: "Incorrect PIN. Please try again."

### 2. Actionable Guidance
- ❌ Before: No guidance
- ✅ After: "Please check your PIN and try again. Make sure Caps Lock is off."

### 3. Retry Functionality
- ❌ Before: User must navigate back and try again
- ✅ After: Retry button for recoverable errors

### 4. Technical Details Available
- ❌ Before: Only error code shown
- ✅ After: Full technical details in expandable section

### 5. Consistent UI
- ❌ Before: Mix of snackbars, dialogs, and inline messages
- ✅ After: Consistent ErrorDialog and ErrorSnackbar

---

## Error Severity Levels

### ✅ Success (0)
- Green background
- Success icon
- Positive message

### ⚠️ Warning (-1 to -4)
- Orange background
- Warning icon
- Actionable message

### ❌ Error (-100 to -186)
- Red background
- Error icon
- Clear explanation

### 🔒 Security (-105, -1006, etc.)
- Dark red background
- Lock icon
- Security-focused message

---

## Recoverable Errors

Errors that show a retry button:
- `-105` - Wrong PIN
- `-1006` - PIN verification failed
- `-131` - Transmission failed
- `-1011` - No response
- `-1013` - Timeout

---

## Testing Scenarios

### 1. Wrong PIN
**Expected:**
- Error dialog appears
- Message: "Incorrect PIN. Please try again."
- Suggested action shown
- Retry button available
- Technical details expandable

### 2. No Token
**Expected:**
- Error snackbar appears
- Message: "No token connected. Please insert your token."
- Details button available

### 3. Certificate Not Found
**Expected:**
- Error snackbar appears
- Message: "No certificates found on token. Please import certificates."
- Suggested action: "Please import certificates to your token first."

### 4. Timeout
**Expected:**
- Error dialog appears
- Message: "Operation timeout. Please try again."
- Retry button available

---

## Integration with Backend

### Error Flow
1. Backend operation fails with APDU status word
2. Backend maps status word to GDM error code
3. Backend returns error via URL callback:
   ```
   frontendapp://gdm-result?status=error&errorCode=-105&errorMsg=Token+login+failed&statusWord=6982
   ```
4. Frontend parses URI with `GDMError.fromUri(uri)`
5. Frontend displays user-friendly error with `ErrorDialog.show()` or `ErrorSnackbar.show()`

### Error Parameters
- `status`: "ok" or "error"
- `errorCode`: GDM error code (-1 to -1015)
- `errorMsg`: Technical error message
- `statusWord`: APDU status word (optional)

---

## Best Practices

### 1. Always Use GDMError
```dart
// ✅ Good
final error = GDMError.fromUri(uri);
ErrorDialog.show(context, error);

// ❌ Bad
ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(content: Text(uri.queryParameters['errorMsg'] ?? 'Error')),
);
```

### 2. Show Appropriate UI
```dart
// For critical errors (PIN, authentication)
ErrorDialog.show(context, error, onRetry: retryFunction);

// For non-critical errors (certificate loading)
ErrorSnackbar.show(context, error);
```

### 3. Provide Retry for Recoverable Errors
```dart
if (error.isRecoverable) {
  ErrorDialog.show(
    context,
    error,
    onRetry: () {
      // Retry the operation
    },
  );
}
```

### 4. Log Technical Details
```dart
LogService().error('Error code: ${error.code}');
LogService().error('Message: ${error.message}');
LogService().error('Status word: ${error.statusWord}');
```

---

## Future Enhancements

### Potential Improvements
1. **Error Analytics:** Track common errors to improve UX
2. **Localization:** Translate error messages to multiple languages
3. **Context-Aware Messages:** Customize messages based on user context
4. **Error History:** Show recent errors in a log viewer
5. **Auto-Retry:** Automatically retry certain operations
6. **Help Links:** Link to documentation for specific errors

---

## Conclusion

The frontend error handling system provides a seamless user experience by:
- ✅ Translating technical error codes to user-friendly messages
- ✅ Providing actionable guidance for resolving issues
- ✅ Offering retry functionality for recoverable errors
- ✅ Maintaining technical details for debugging
- ✅ Ensuring consistent error display across the app

**Result:** Users can now understand and resolve errors themselves, reducing support burden and improving satisfaction.
