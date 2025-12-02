# PKCS#11 Standard Functions Implementation

## Overview
Implemented proper PKCS#11 certificate enumeration using standard object management functions instead of relying on APDU fallback.

## Changes Made

### 1. New File: `PKCS11CertificateEnumerator.swift`
Created a dedicated class that uses standard PKCS#11 functions:

**Functions Used:**
- `C_GetSlotList()` - Get available slots with tokens
- `C_OpenSession()` - Open a session on the token
- `C_Login()` - Authenticate with PIN
- `C_FindObjectsInit()` - Initialize object search
- `C_FindObjects()` - Find certificate objects
- `C_FindObjectsFinal()` - Finalize search
- `C_GetAttributeValue()` - Get certificate data and attributes
- `C_Logout()` - Logout from session
- `C_CloseSession()` - Close session

**Key Features:**
- Searches for all certificate objects (CKO_CERTIFICATE class)
- Retrieves certificate value (CKA_VALUE attribute)
- Retrieves certificate label (CKA_LABEL attribute)
- Proper error handling and logging
- Returns certificates in the same format as APDU method

### 2. Updated: `PKCS11CertificateFinder.swift`
Modified to use the new enumerator as the first strategy:

**Search Strategy Order:**
1. **PKCS#11 Standard Enumeration** (NEW) - Uses `PKCS11CertificateEnumerator`
2. **Legacy PKCS#11 Session Search** - Existing multi-strategy search
3. **APDU Fallback** - Direct card communication

### 3. Updated: `certificate_parser.dart`
Fixed the certificate chain parsing to properly extract multiple certificates from a SET structure:

**Improvements:**
- Properly tracks SET structure boundaries
- Skips padding bytes correctly
- When encountering unknown tags, parses their length and skips the entire structure
- Adds debug logging for extraction process

## Available PKCS#11 Functions in Library

The `libtrustokenP11Lib_iOS_V3.1.a` library provides all standard PKCS#11 functions:

### Object Management
- ✅ `C_CreateObject()` - Create new objects
- ✅ `C_DestroyObject()` - Delete objects
- ✅ `C_CopyObject()` - Copy objects
- ✅ `C_FindObjectsInit()` - Initialize object search
- ✅ `C_FindObjects()` - Find objects matching template
- ✅ `C_FindObjectsFinal()` - Finalize search operation
- ✅ `C_GetAttributeValue()` - Get object attributes
- ✅ `C_SetAttributeValue()` - Set object attributes

### Session Management
- ✅ `C_GetSlotList()` - List available slots
- ✅ `C_GetSlotInfo()` - Get slot information
- ✅ `C_GetTokenInfo()` - Get token information
- ✅ `C_OpenSession()` - Open session
- ✅ `C_CloseSession()` - Close session
- ✅ `C_GetSessionInfo()` - Get session info
- ✅ `C_Login()` - Login to token
- ✅ `C_Logout()` - Logout from token

### Other Functions
- ✅ `C_GetInfo()` - Get library info
- ✅ `C_GetFunctionList()` - Get function pointers
- ✅ `C_GetMechanismList()` - List supported mechanisms
- ✅ `C_GetMechanismInfo()` - Get mechanism details
- ✅ `C_SetPIN()` - Change PIN

## Testing

To test the new implementation:

1. **Build the GDM app** with the new `PKCS11CertificateEnumerator.swift` file
2. **Add the file to Xcode project** (Runner target)
3. **Run the app** and select a token
4. **Load certificates** - should now use PKCS#11 standard functions first
5. **Check logs** - will show which strategy succeeded

## Expected Behavior

### Success Case (PKCS#11 Works)
```
🔍 Starting PKCS#11 certificate enumeration...
✅ Found 1 slot(s)
🎯 Using slot ID: 0
✅ Session opened: 12345
✅ Logged in successfully
🔍 Searching for certificate objects...
✅ Find operation initialized
✅ Found 3 certificate object(s)
📜 Processing certificate object handle: 1
📏 Certificate size: 2985 bytes
✅ Certificate 1: 2985 bytes
...
✅ Found 3 certificate(s) using PKCS#11
```

### Fallback Case (APDU Used)
```
🔍 Starting PKCS#11 certificate enumeration...
❌ Failed to open session: 0x...
📋 Strategy 2: Trying legacy PKCS#11 session search...
❌ Login failed...
🔄 Falling back to APDU method...
✅ APDU search complete: Found 1 certificate(s)
```

## Benefits

1. **Standards Compliant** - Uses official PKCS#11 API
2. **More Reliable** - Less dependent on token-specific file structures
3. **Better Performance** - Direct object access vs. file system navigation
4. **Proper Enumeration** - Finds all certificates automatically
5. **Cleaner Code** - Separates concerns (PKCS#11 vs. APDU)

## Next Steps

1. Add the new file to Xcode project
2. Test with real token
3. Verify all 3 certificates are found
4. Check certificate chain parsing in Flutter app
5. If successful, can remove APDU fallback code (optional)

## Files Modified

- ✅ `gdm/ios/Runner/PKCS11CertificateEnumerator.swift` (NEW)
- ✅ `gdm/ios/Runner/PKCS11CertificateFinder.swift` (UPDATED)
- ✅ `thirdpartyapp/lib/utils/certificate_parser.dart` (UPDATED)
