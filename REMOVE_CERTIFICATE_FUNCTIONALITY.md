# Remove Certificate Functionality

## Summary
Remove all certificate loading and display functionality from both GDM and third-party apps.

## Changes Required

### 1. Third-Party App (`thirdpartyapp/lib/screens/home_screen.dart`)

#### State Variables to Remove:
```dart
// Certificate state
List<Map<String, dynamic>>? _certificates;
bool _isLoadingCertificates = false;
```

#### Methods to Remove:
1. `_loadCertificates()` - Lines ~69-95
2. `_handleCertificateResult()` - Lines ~197-280
3. `_promptForPinAndLoadCertificates()` - Lines ~282-330
4. `_parseCertificates()` - Lines ~871-942
5. `_showCertificatesBottomSheet()` - Lines ~945-1010
6. `_buildRawCertificateCard()` - Lines ~1012+

#### Code Blocks to Remove:

**In `initState()`:**
```dart
// Remove this line:
_loadCertificates();
```

**In `handleResult()`:**
```dart
// Remove this block:
if (_isLoadingCertificates) {
  _handleCertificateResult(uri);
  return;
}
```

**In `_startPdfSigning()`:**
```dart
// Remove certificate check:
if (_certificates == null || _certificates!.isEmpty) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Please wait for certificates to load')),
  );
  return;
}

// Remove this line:
_showCertificatesBottomSheet();
```

**In UI Build Method:**
- Remove certificate count display
- Remove "Load Certificates" button
- Remove "View Certificates" button
- Remove certificate-related info rows

### 2. GDM App

The GDM app doesn't have certificate loading in the main code, so no changes needed.

### 3. Services to Keep

Keep these services as they're used for other operations:
- ✅ `GDMService` - Used for signing operations
- ✅ `TokenService` - Used for token selection
- ✅ `LogService` - Used for logging
- ✅ `PdfSigningService` - Used for PDF signing

### 4. Models to Keep

Keep these models:
- ✅ `CertificateInfo` - May be used elsewhere
- ✅ `GDMError` - Used for error handling

### 5. Utils to Keep

Keep these utilities:
- ✅ `Base64Sanitizer` - May be used for other data
- ✅ `ASN1CertificateDecoder` - Keep for future use

## Alternative: Comment Out Instead of Delete

If you want to keep the code for future reference, you can comment it out instead:

```dart
// CERTIFICATE FUNCTIONALITY DISABLED
/*
Future<void> _loadCertificates() async {
  // ... code ...
}
*/
```

## Simplified PDF Signing Flow

After removing certificates, PDF signing will work like this:

1. User selects PDF file
2. User enters signer name
3. User enters PIN
4. App computes PDF hash
5. App sends hash to GDM for signing
6. GDM returns signature
7. App embeds signature in PDF

No certificate selection needed - GDM will use the default certificate on the token.

## Testing After Removal

1. ✅ Token selection should still work
2. ✅ PIN verification should still work
3. ✅ PDF signing should still work (without certificate selection)
4. ✅ Logging should still work
5. ✅ Error handling should still work

## Files to Modify

1. `thirdpartyapp/lib/screens/home_screen.dart` - Remove certificate UI and logic
2. No changes needed in GDM app

## Estimated Lines to Remove

Approximately 500-700 lines of code related to:
- Certificate loading
- Certificate parsing
- Certificate display
- Certificate selection UI

## Benefits

1. **Simpler Code** - Less complexity
2. **Faster Loading** - No certificate enumeration
3. **Fewer Errors** - Less code to fail
4. **Easier Maintenance** - Less code to maintain

## Would you like me to:

A. **Create a new simplified version** of `home_screen.dart` without certificates?
B. **Comment out** the certificate code instead of deleting?
C. **Create a patch file** showing exact changes?
D. **Just remove specific methods** one by one?

Let me know which approach you prefer!
